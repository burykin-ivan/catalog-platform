const status = document.querySelector("#status");
const list = document.querySelector("#products");
const refresh = document.querySelector("#refresh");
const price = new Intl.NumberFormat("ru-RU", {
  style: "currency",
  currency: "RUB",
  maximumFractionDigits: 0,
});

async function loadProducts() {
  refresh.disabled = true;
  status.textContent = "Загрузка каталога…";
  try {
    const response = await fetch("/api/products", { cache: "no-store" });
    if (!response.ok) throw new Error("Catalog request failed");
    const { items } = await response.json();
    list.replaceChildren(...items.map((item) => {
      const row = document.createElement("li");
      const name = document.createElement("strong");
      const details = document.createElement("span");
      name.textContent = item.name;
      details.textContent = item.category + " · " + price.format(item.price_rub);
      row.append(name, details);
      return row;
    }));
    status.textContent = "Позиций в каталоге: " + items.length;
  } catch {
    list.replaceChildren();
    status.textContent = "Каталог временно недоступен. Попробуйте обновить страницу.";
  } finally {
    refresh.disabled = false;
  }
}

refresh.addEventListener("click", loadProducts);
loadProducts();
