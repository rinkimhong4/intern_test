const express = require("express");
const cors = require("cors");
const productsRouter = require("./routes/products");
require("dotenv").config();

const app = express();
app.use(
  cors({
    origin: "http://192.168.0.138:3000",
    methods: ["GET", "POST", "PUT", "DELETE"],
    allowedHeaders: ["Content-Type"],
  })
);

app.use(express.json());

app.use("/products", productsRouter);

const PORT = process.env.PORT || 3000;
app.listen(PORT, () => console.log(`http://localhost:${PORT}/products/`));
