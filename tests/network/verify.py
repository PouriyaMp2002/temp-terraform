#!/usr/bin/env python3
"""Read-only AWS checks + SSM test commands. Run from tests/network/dev or prod."""
import argparse
import ipaddress
import json
import shlex
import subprocess
import sys
import time


def run(args):
    p = subprocess.run(args, text=True, capture_output=True)
    if p.returncode:
        raise RuntimeError(f"{' '.join(args[:4])}: {p.stderr.strip()}")
    return p.stdout


def check(ok, message):
    if not ok:
        raise RuntimeError(message)
    print(f"PASS: {message}", flush=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--mode", choices=["healthy", "route", "sg", "nacl", "s3-policy"], default="healthy")
    parser.add_argument("--egress-log", action="store_true", help="Print dev lab's periodic egress log after restoring its route")
    args = parser.parse_args()
    lab = json.loads(run(["terraform", "output", "-json", "lab"]))
    mode = args.mode
    check(lab["fault_mode"] == mode, "Applied Terraform fault mode matches requested test")

    def aws(*parts):
        return json.loads(run(["aws", "--region", lab["region"], "--output", "json", "--no-cli-pager", *parts]))

    def route_table(rt):
        return aws("ec2", "describe-route-tables", "--route-table-ids", rt)["RouteTables"][0]

    def associated(rt, subnet):
        return any(a.get("SubnetId") == subnet and a.get("AssociationState", {}).get("State", "associated") == "associated" for a in rt["Associations"])

    def has_route(rt, destination_key, destination, target_key, target):
        return any(r.get(destination_key) == destination and r.get(target_key) == target and r.get("State") == "active" for r in rt["Routes"])

    def default_routes(rt):
        return [r for r in rt["Routes"] if r.get("DestinationCidrBlock") == "0.0.0.0/0" or r.get("DestinationIpv6CidrBlock") == "::/0"]

    def wait_online(instance):
        deadline = time.monotonic() + 420
        while time.monotonic() < deadline:
            info = aws("ssm", "describe-instance-information", "--filters", f"Key=InstanceIds,Values={instance}")
            if any(x["PingStatus"] == "Online" for x in info["InstanceInformationList"]):
                return
            time.sleep(10)
        raise RuntimeError(f"SSM did not become Online for {instance}. Check NAT, outbound HTTPS, IAM and agent.")

    def remote(instance, commands):
        wait_online(instance)
        cmd = aws("ssm", "send-command", "--instance-ids", instance, "--document-name", "AWS-RunShellScript", "--parameters", json.dumps({"commands": commands, "executionTimeout": ["120"]}), "--timeout-seconds", "180")["Command"]["CommandId"]
        deadline = time.monotonic() + 240
        while time.monotonic() < deadline:
            try:
                result = aws("ssm", "get-command-invocation", "--command-id", cmd, "--instance-id", instance)
            except RuntimeError as err:
                if "InvocationDoesNotExist" not in str(err):
                    raise
                time.sleep(3)
                continue
            if result["Status"] in ("Pending", "InProgress", "Delayed", "Cancelling"):
                time.sleep(3)
                continue
            print(f"SSM {instance}: {result['Status']}\n{result.get('StandardOutputContent', '')}", flush=True)
            if result["Status"] != "Success":
                raise RuntimeError(result.get("StandardErrorContent") or result["Status"])
            return result.get("StandardOutputContent", "")
        raise RuntimeError(f"Run Command {cmd} did not finish in time")

    def q(s):
        return shlex.quote(str(s))

    def s3_commands(expect_denial):
        command = f"aws --region {q(lab['region'])} --no-cli-pager s3api get-object --bucket {q(lab['bucket'])} --key test.txt /tmp/nettest-object"
        if expect_denial:
            return ["rm -f /tmp/nettest-object /tmp/nettest-error", f"if {command} >/tmp/nettest-error 2>&1; then echo 'Unexpected S3 success'; exit 1; fi", "cat /tmp/nettest-error", "grep -Eiq 'AccessDenied|Forbidden|403' /tmp/nettest-error", "echo S3_DENIED"]
        return ["rm -f /tmp/nettest-object", f"{command} >/dev/null", f"test \"$(cat /tmp/nettest-object)\" = {q(lab['test_text'])}", "echo S3_ENDPOINT_OK"]

    # Inspect the deployed routing and the gateway endpoint's actual associations.
    endpoint = aws("ec2", "describe-vpc-endpoints", "--vpc-endpoint-ids", lab["s3_endpoint_id"])["VpcEndpoints"][0]
    check(endpoint["VpcEndpointType"] == "Gateway" and endpoint["State"] == "available" and endpoint["VpcId"] == lab["vpc_id"], "S3 gateway endpoint available in the correct VPC")
    check(endpoint["ServiceName"] == f"com.amazonaws.{lab['region']}.s3", "Endpoint service is regional S3")
    prefix = aws("ec2", "describe-prefix-lists", "--filters", f"Name=prefix-list-name,Values={endpoint['ServiceName']}")["PrefixLists"][0]["PrefixListId"]
    public = route_table(lab["public_route_table_id"])
    check(has_route(public, "DestinationCidrBlock", "0.0.0.0/0", "GatewayId", lab["internet_gateway_id"]), "Public route table points to the internet gateway")
    for az, subnet in lab["public_subnet_ids"].items():
        check(associated(public, subnet), f"Public {az} explicitly associated")
    nat_ids = lab["nat_gateway_ids"]
    nats = aws("ec2", "describe-nat-gateways", "--nat-gateway-ids", *nat_ids.values())["NatGateways"]
    nat_by_id = {n["NatGatewayId"]: n for n in nats}
    for az, nat_id in nat_ids.items():
        nat = nat_by_id[nat_id]
        check(nat["State"] == "available" and nat["SubnetId"] == lab["public_subnet_ids"][az] and any(a.get("PublicIp") == lab["nat_public_ips"][az] for a in nat["NatGatewayAddresses"]), f"NAT {az} available in the expected public subnet and using the expected EIP")
    for az, rt_id in lab["private_route_table_ids"].items():
        rt = route_table(rt_id)
        nat_az = lab["nat_for_az"][az]
        check(associated(rt, lab["private_subnet_ids"][az]), f"Application {az} explicitly associated")
        check(has_route(rt, "DestinationCidrBlock", "0.0.0.0/0", "NatGatewayId", nat_ids[nat_az]), f"Application {az} routes through NAT {nat_az}")
        check(rt_id in endpoint["RouteTableIds"] and has_route(rt, "DestinationPrefixListId", prefix, "GatewayId", endpoint["VpcEndpointId"]), f"Application {az} has active S3 prefix-list route")
    for key, rt_id in lab["isolated_route_table_ids"].items():
        rt = route_table(rt_id)
        check(not default_routes(rt) and len(rt["Routes"]) == 1 and has_route(rt, "DestinationCidrBlock", lab["vpc_cidr"], "GatewayId", "local"), f"Isolated {key} has only the local IPv4 route")
        if key in ("db-a", "db-b"):
            check(associated(rt, lab["database_subnet_ids"][key[-1]]), f"{key} explicitly associated")
    flow = aws("ec2", "describe-flow-logs", "--filter", f"Name=resource-id,Values={lab['vpc_id']}")["FlowLogs"]
    check(any(f.get("FlowLogStatus") == "ACTIVE" and f.get("DeliverLogsStatus") == "SUCCESS" and f.get("TrafficType") == "ALL" and f.get("LogGroupName") == lab["flow_log_group_name"] for f in flow), "VPC Flow Logs active and delivering ALL traffic to CloudWatch")

    # Read actual bucket policy: proves the test role is denied via any other path.
    policy = json.loads(aws("s3api", "get-bucket-policy", "--bucket", lab["bucket"])["Policy"])
    stmt = next(s for s in policy["Statement"] if s["Sid"] == "RequireGatewayEndpointForProbe")
    role = aws("iam", "get-role", "--role-name", lab["role_name"])["Role"]["Arn"]
    expected_endpoint = "vpce-00000000000000000" if mode == "s3-policy" else lab["s3_endpoint_id"]
    check(stmt["Effect"] == "Deny" and stmt["Principal"]["AWS"] == role and stmt["Action"] == "s3:GetObject" and stmt["Resource"] == f"arn:aws:s3:::{lab['bucket']}/test.txt" and stmt["Condition"]["StringNotEquals"]["aws:SourceVpce"] == expected_endpoint, "Test object bucket policy enforces expected VPC endpoint for the probe role")

    # Run real DNS, NAT and S3 requests from both private EC2 instances.
    for az, probe in lab["probes"].items():
        instance = aws("ec2", "describe-instances", "--instance-ids", probe["id"])["Reservations"][0]["Instances"][0]
        check(not instance.get("PublicIpAddress") and instance["SubnetId"] == lab["private_subnet_ids"][az] and instance["MetadataOptions"]["HttpTokens"] == "required", f"Probe {az} is private and requires IMDSv2")
        nat_ip = lab["nat_public_ips"][lab["nat_for_az"][az]]
        ipaddress.IPv4Address(nat_ip)
        commands = ["set -eu", f"getent ahostsv4 s3.{lab['region']}.amazonaws.com", "IP=$(curl -4fsS --connect-timeout 5 --max-time 15 https://checkip.amazonaws.com)", "echo NAT_IP=$IP", f"test \"$IP\" = {q(nat_ip)}", *s3_commands(mode == "s3-policy")]
        remote(probe["id"], commands)
        check(True, f"Probe {az}: expected DNS, NAT IP and S3 result")

    fault = lab["fault"]
    if fault:
        rt = route_table(fault["rt"])
        check(associated(rt, fault["subnet"]) and fault["rt"] not in endpoint["RouteTableIds"], "Fault subnet is independent and has no S3 gateway route")
        if mode == "route":
            check(not default_routes(rt), "Fault subnet has no default route (isolated test only)")
            print("Route fault active: keep it applied until the periodic egress probe records a failure. Restore healthy, then run --egress-log.")
        else:
            check(has_route(rt, "DestinationCidrBlock", "0.0.0.0/0", "NatGatewayId", nat_ids["a"]), "Fault subnet has its own NAT route")
            remote(fault["id"], ["set -eu", "systemctl is-active network-test-http.service", "systemctl is-active network-egress-probe.timer", "IP=$(curl -4fsS --connect-timeout 5 --max-time 15 https://checkip.amazonaws.com)", "echo NAT_IP=$IP", f"test \"$IP\" = {q(lab['nat_public_ips']['a'])}", *s3_commands(True)])
            check(True, "NAT-only negative control: same test role, S3 access denied")
            if args.egress_log:
                remote(fault["id"], ["tail -60 /var/log/network-egress-probe.log"])
        address = f"http://{fault['ip']}:8080/"
        if mode in ("sg", "nacl"):
            commands = [f"if curl -fsS --connect-timeout 4 --max-time 8 {q(address)}; then echo 'Unexpected HTTP success'; exit 1; else rc=$?; echo CURL_RC=$rc; test \"$rc\" = 28; fi"]
        else:
            commands = [f"test \"$(curl -fsS --connect-timeout 4 --max-time 8 {q(address)})\" = network-lab-ok"]
        remote(lab["probes"]["a"]["id"], commands)
        check(True, f"Private HTTP test behaves as expected in {mode} mode")
        print(f"Flow Logs filter: interfaceId = '{fault['eni']}' and dstPort = 8080")
    print(f"ALL CHECKS PASSED: {lab['environment']} / {mode}")


if __name__ == "__main__":
    try:
        main()
    except (RuntimeError, ValueError, KeyError, OSError, StopIteration) as error:
        print(f"FAIL: {error}", file=sys.stderr)
        sys.exit(1)
