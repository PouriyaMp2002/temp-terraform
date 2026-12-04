import React, { useEffect, useState } from "react";
import { createRoot } from "react-dom/client";
import "./style.css";


async function apiRequest(path, options = {}) {
  const response = await fetch(`/api${path}`, options);

  if (!response.ok) {
    throw new Error(
      `Request failed: HTTP ${response.status}`
    );
  }

  return response.json();
}


function App() {
  const [products, setProducts] = useState([]);
  const [name, setName] = useState("");
  const [description, setDescription] = useState("");
  const [price, setPrice] = useState("");
  const [image, setImage] = useState(null);

  const [message, setMessage] = useState("");
  const [loading, setLoading] = useState(false);


  async function loadProducts() {
    try {
      const result = await apiRequest("/products");
      setProducts(result);
    } catch (error) {
      setMessage(error.message);
    }
  }


  useEffect(() => {
    loadProducts();
  }, []);


  async function createProduct(event) {
    event.preventDefault();

    setLoading(true);
    setMessage("");

    let created = false;

    try {
      if (image && image.size > 5 * 1024 * 1024) {
        throw new Error("Maximum image size is 5 MiB");
      }

      const product = await apiRequest("/products", {
        method: "POST",
        headers: {
          "Content-Type": "application/json"
        },
        body: JSON.stringify({
          name,
          description,
          price
        })
      });

      created = true;

      if (image) {
        await apiRequest(
          `/products/${product.id}/image`,
          {
            method: "PUT",
            body: image
          }
        );
      }

      setMessage("Product created successfully");

    } catch (error) {
      setMessage(
        created
          ? `Product created, but image upload failed: ${error.message}`
          : error.message
      );
    } finally {
      if (created) {
        setName("");
        setDescription("");
        setPrice("");
        setImage(null);

        document.getElementById("image-input").value = "";
      }

      await loadProducts();
      setLoading(false);
    }
  }


  async function updateImage(productId, file) {
    if (!file) return;

    try {
      await apiRequest(
        `/products/${productId}/image`,
        {
          method: "PUT",
          body: file
        }
      );

      setMessage("Product image updated");
      await loadProducts();

    } catch (error) {
      setMessage(error.message);
    }
  }


  return (
    <main>
      <header>
        <p className="eyebrow">AWS EKS PLATFORM</p>
        <h1>Ecommerce Dashboard</h1>
        <p>Product catalog and object storage</p>
      </header>

      <section className="panel">
        <h2>Create a product</h2>

        <form onSubmit={createProduct}>
          <label>
            Product name
            <input
              value={name}
              onChange={e => setName(e.target.value)}
              maxLength={150}
              required
            />
          </label>

          <label>
            Description
            <textarea
              value={description}
              onChange={e => setDescription(e.target.value)}
              maxLength={1000}
            />
          </label>

          <label>
            Price (€)
            <input
              type="number"
              min="0"
              step="0.01"
              value={price}
              onChange={e => setPrice(e.target.value)}
              required
            />
          </label>

          <label>
            Product image
            <input
              id="image-input"
              type="file"
              accept="image/png,image/jpeg"
              onChange={e => setImage(e.target.files[0])}
            />
          </label>

          <button disabled={loading}>
            {loading ? "Saving..." : "Create product"}
          </button>
        </form>

        {message && (
          <p role="status">{message}</p>
        )}
      </section>

      <section>
        <div className="section-heading">
          <h2>Products ({products.length})</h2>
          <button onClick={loadProducts}>Refresh</button>
        </div>

        <div className="products">
          {products.map(product => (
            <article key={product.id}>
              {product.image_url ? (
                <img
                  src={product.image_url + "?v=" + Date.now()}
                  alt={product.name}
                />
              ) : (
                <div className="placeholder">No image</div>
              )}

              <div className="product-content">
                <h3>{product.name}</h3>
                <p>{product.description}</p>

                <strong>
                  €{Number(product.price).toFixed(2)}
                </strong>

                <label className="upload">
                  Replace image
                  <input
                    type="file"
                    accept="image/png,image/jpeg"
                    onChange={e =>
                      updateImage(
                        product.id,
                        e.target.files[0]
                      )
                    }
                  />
                </label>
              </div>
            </article>
          ))}
        </div>

        {products.length === 0 && (
          <p>No products yet. Create your first product.</p>
        )}
      </section>
    </main>
  );
}


createRoot(
  document.getElementById("root")
).render(<App />);