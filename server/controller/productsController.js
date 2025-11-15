const sql = require("mssql");
const dbConfig = require("../config/dbconfig");

function validateProduct(res, { productName, price, stock }) {
  if (!productName || productName.trim().length < 2) {
    return res
      .status(400)
      .json({ error: "Product name must be at least 2 characters" });
  }

  if (price == null || isNaN(price) || price <= 0) {
    return res.status(400).json({ error: "Price must be a positive number" });
  }

  if (stock == null || isNaN(stock) || stock < 0) {
    return res
      .status(400)
      .json({ error: "Stock must be a non-negative integer" });
  }

  if (!Number.isInteger(stock)) {
    return res
      .status(400)
      .json({ error: "Stock must be an integer, not decimal" });
  }

  return null;
}

async function getAll(req, res) {
  try {
    const pool = await sql.connect(dbConfig);
    const result = await pool
      .request()
      .query(`SELECT * FROM PRODUCTS ORDER BY PRODUCTID`);
    res.json(result.recordset);
  } catch (err) {
    console.error(err);
    res.status(500).json({ error: "Database error" });
  }
}

async function getById(req, res) {
  try {
    const id = parseInt(req.params.id);
    const pool = await sql.connect(dbConfig);

    const result = await pool
      .request()
      .input("id", sql.Int, id)
      .query("SELECT * FROM PRODUCTS WHERE PRODUCTID = @id");

    if (result.recordset.length === 0)
      return res.status(404).json({ error: "Product not found" });

    res.json(result.recordset[0]);
  } catch (err) {
    console.error(err);
    res.status(500).json({ error: "Database error" });
  }
}

async function create(req, res) {
  const { PRODUCTNAME: productName, PRICE: price, STOCK: stock } = req.body;

  const error = validateProduct(res, { productName, price, stock });
  if (error) return;

  try {
    const pool = await sql.connect(dbConfig);
    const result = await pool
      .request()
      .input("productName", sql.VarChar(255), productName)
      .input("price", sql.Decimal(10, 2), price)
      .input("stock", sql.Int, stock)
      .query(
        `INSERT INTO PRODUCTS (PRODUCTNAME, PRICE, STOCK)
         VALUES (@productName, @price, @stock);
         SELECT SCOPE_IDENTITY() AS id`
      );

    res.status(201).json({ id: result.recordset[0].id });
  } catch (err) {
    console.error(err);
    res.status(500).json({ error: "Database error" });
  }
}

async function update(req, res) {
  const id = parseInt(req.params.id);
  if (!id) return res.status(400).json({ error: "Invalid ID" });

  const { PRODUCTNAME: productName, PRICE: price, STOCK: stock } = req.body;

  if (!productName || productName.trim().length < 2) {
    return res
      .status(400)
      .json({ error: "Product name must be at least 2 characters" });
  }

  if (price == null || Number(price) <= 0) {
    return res.status(400).json({ error: "Price must be a positive number" });
  }

  if (stock == null || Number(stock) < 0) {
    return res
      .status(400)
      .json({ error: "Stock must be a non-negative integer" });
  }

  if (!Number.isInteger(Number(stock))) {
    return res
      .status(400)
      .json({ error: "Stock must be an integer (no decimals)" });
  }

  try {
    const pool = await sql.connect(dbConfig);
    await pool
      .request()
      .input("id", sql.Int, id)
      .input("productName", sql.VarChar(255), productName)
      .input("price", sql.Decimal(10, 2), Number(price))
      .input("stock", sql.Int, Number(stock)).query(`
        UPDATE PRODUCTS
        SET PRODUCTNAME=@productName, PRICE=@price, STOCK=@stock
        WHERE PRODUCTID=@id
      `);

    res.json({ message: "Updated successfully" });
  } catch (err) {
    console.error(err);
    res.status(500).json({ error: err.message });
  }
}

async function remove(req, res) {
  try {
    const id = parseInt(req.params.id);
    const pool = await sql.connect(dbConfig);
    await pool
      .request()
      .input("id", sql.Int, id)
      .query(`DELETE FROM PRODUCTS WHERE PRODUCTID = @id`);

    res.json({ message: "Product deleted" });
  } catch (err) {
    console.error(err);
    res.status(500).json({ error: "Database error" });
  }
}

module.exports = { getAll, getById, create, update, remove };
