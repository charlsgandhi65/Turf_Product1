const path = require("path");
const express = require("express");
const cors = require("cors");
const dotenv = require("dotenv");
dotenv.config({ path: path.resolve(__dirname, "..", ".env") });

const paymentsRoutes = require("./routes/payments");
const bookingsRoutes = require("./routes/bookings");

const app = express();

app.use(cors());
app.use(express.json());
app.use("/api/payments", paymentsRoutes);
app.use("/api/bookings", bookingsRoutes);

app.get("/health", (req, res) => {
  res.json({ status: "ok" });
});

const port = Number(process.env.PAYMENT_PORT || 5003);
app.listen(port, () => {
  console.log(`Payment service listening on port ${port}`);
});
