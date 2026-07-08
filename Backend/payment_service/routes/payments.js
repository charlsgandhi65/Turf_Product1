const express = require("express");
const crypto = require("crypto");
const Razorpay = require("razorpay");
const db = require("../db");

const router = express.Router();

const razorpay = new Razorpay({
  key_id: process.env.RAZORPAY_KEY_ID,
  key_secret: process.env.RAZORPAY_KEY_SECRET,
});

router.post("/create-order", async (req, res) => {
  try {
    const { booking_id, amount } = req.body || {};

    if (!booking_id || typeof amount !== "number") {
      return res.status(400).json({ error: "booking_id and amount are required" });
    }

    if (!Number.isFinite(amount) || amount <= 0) {
      return res.status(400).json({ error: "amount must be a positive number" });
    }

    const amountInPaise = Math.round(amount * 100);

    const order = await razorpay.orders.create({
      amount: amountInPaise,
      currency: "INR",
      receipt: `booking_${booking_id}`,
      notes: {
        booking_id: String(booking_id),
      },
    });

    return res.status(200).json({
      order_id: order.id,
      amount: order.amount,
      currency: order.currency,
    });
  } catch (error) {
    const status = Number(error?.statusCode) || 500;
    const message =
      error?.error?.description ||
      error?.error?.reason ||
      error?.message ||
      "Failed to create Razorpay order";
    console.error("Create order failed:", error);
    return res.status(status).json({ error: message });
  }
});

router.post("/verify", async (req, res) => {
  try {
    const {
      booking_id,
      razorpay_order_id,
      razorpay_payment_id,
      razorpay_signature,
    } = req.body || {};

    if (!booking_id || !razorpay_order_id || !razorpay_payment_id || !razorpay_signature) {
      return res.status(400).json({ error: "Missing required fields" });
    }

    const body = `${razorpay_order_id}|${razorpay_payment_id}`;
    const expectedSignature = crypto
      .createHmac("sha256", process.env.RAZORPAY_KEY_SECRET)
      .update(body)
      .digest("hex");

    if (expectedSignature !== razorpay_signature) {
      return res.status(400).json({ error: "Invalid payment signature" });
    }

    // TODO: Update the payment record for this booking.
    // Example (adjust table/column names to your schema):
    // await db.execute(
    //   "UPDATE turf_payment SET status = 'paid', razorpay_payment_id = ? WHERE booking_id = ?",
    //   [razorpay_payment_id, booking_id]
    // );

    return res.status(200).json({ success: true });
  } catch (error) {
    console.error("Verify payment failed:", error);
    return res.status(500).json({ error: "Payment verification failed" });
  }
});

module.exports = router;
