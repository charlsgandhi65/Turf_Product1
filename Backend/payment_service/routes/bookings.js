const express = require("express");
const crypto = require("crypto");
const db = require("../db");

const router = express.Router();

const generateBookingCode = () => {
  return crypto.randomBytes(6).toString("hex").toUpperCase();
};

router.post("/initiate", async (req, res) => {
  const connection = await db.getConnection();
  try {
    const {
      user_id,
      turf_id,
      sport_id,
      booking_date,
      start_time,
      end_time,
      price_per_hour,
      turf_amount,
      expires_at,
      operator_user_id,
      payment_method,
      razorpay_order_id,
    } = req.body || {};

    if (!user_id || !turf_id || !sport_id || !booking_date || !start_time || !end_time) {
      return res.status(400).json({ error: "Missing required booking fields" });
    }

    if (!price_per_hour || !turf_amount || !expires_at || !operator_user_id || !payment_method) {
      return res.status(400).json({ error: "Missing required payment fields" });
    }

    if (!razorpay_order_id) {
      return res.status(400).json({ error: "razorpay_order_id is required" });
    }

    const bookingCode = generateBookingCode();
    const grossAmount = Number(turf_amount);
    const platformFee = Math.round(grossAmount * 0.10 * 100) / 100;
    const operatorAmount = Math.max(0, grossAmount - platformFee);

    await connection.beginTransaction();

    // Insert booking row
    // turf_booking: booking_status='pending' until payment confirmation
    const [bookingResult] = await connection.execute(
      `
      INSERT INTO turf_booking (
        user_id,
        booking_code,
        turf_id,
        sport_id,
        booking_date,
        start_time,
        end_time,
        price_per_hour,
        turf_amount,
        booking_status,
        expires_at
      ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, 'pending', ?)
      `,
      [
        user_id,
        bookingCode,
        turf_id,
        sport_id,
        booking_date,
        start_time,
        end_time,
        price_per_hour,
        turf_amount,
        expires_at,
      ]
    );

    const bookingId = bookingResult.insertId;

    // Insert payment row
    // turf_payment: payment_status='pending' and payment_reference_id mapped to Razorpay order id
    await connection.execute(
      `
      INSERT INTO turf_payment (
        booking_id,
        turf_id,
        customer_user_id,
        operator_user_id,
        payment_reference_id,
        payment_method,
        operator_amount,
        platform_fee,
        gross_amount,
        payment_status,
        payment_time
      ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, 'pending', NOW())
      `,
      [
        bookingId,
        turf_id,
        user_id,
        operator_user_id,
        razorpay_order_id,
        payment_method,
        operatorAmount,
        platformFee,
        grossAmount,
      ]
    );

    await connection.commit();

    return res.status(201).json({
      booking_id: bookingId,
      booking_code: bookingCode,
      payment_reference_id: razorpay_order_id,
    });
  } catch (error) {
    await connection.rollback();
    console.error("Booking initiate failed:", error);
    return res.status(500).json({ error: "Failed to initiate booking" });
  } finally {
    connection.release();
  }
});

router.post("/confirm", async (req, res) => {
  const connection = await db.getConnection();
  try {
    const { razorpay_order_id, razorpay_payment_id } = req.body || {};

    if (!razorpay_order_id || !razorpay_payment_id) {
      return res.status(400).json({ error: "Missing Razorpay identifiers" });
    }

    await connection.beginTransaction();

    // Locate payment row by temporary Razorpay order id
    const [paymentRows] = await connection.execute(
      `
      SELECT turf_payment_id, booking_id
      FROM turf_payment
      WHERE payment_reference_id = ? AND payment_status = 'pending'
      LIMIT 1
      `,
      [razorpay_order_id]
    );

    if (!paymentRows.length) {
      await connection.rollback();
      return res.status(404).json({ error: "Payment reference not found" });
    }

    const { booking_id: bookingId } = paymentRows[0];

    // Update booking status to completed after payment
    await connection.execute(
      `
      UPDATE turf_booking
      SET booking_status = 'completed'
      WHERE booking_id = ? AND booking_status IN ('pending', 'confirmed')
      `,
      [bookingId]
    );

    // Update payment status and replace reference id with final payment id
    await connection.execute(
      `
      UPDATE turf_payment
      SET payment_status = 'paid',
          payment_reference_id = ?,
          payment_time = NOW()
      WHERE booking_id = ? AND payment_reference_id = ?
      `,
      [razorpay_payment_id, bookingId, razorpay_order_id]
    );

    await connection.commit();

    return res.status(200).json({
      booking_id: bookingId,
      payment_id: razorpay_payment_id,
    });
  } catch (error) {
    await connection.rollback();
    console.error("Booking confirm failed:", error);
    return res.status(500).json({ error: "Failed to confirm booking" });
  } finally {
    connection.release();
  }
});

router.post("/confirm-page", async (req, res) => {
  const connection = await db.getConnection();
  try {
    const { booking_id } = req.body || {};

    if (!booking_id) {
      return res.status(400).json({ error: "booking_id is required" });
    }

    await connection.beginTransaction();

    const [rows] = await connection.execute(
      `
      SELECT booking_id, booking_status, expires_at
      FROM turf_booking
      WHERE booking_id = ?
      LIMIT 1
      `,
      [booking_id]
    );

    if (!rows.length) {
      await connection.rollback();
      return res.status(404).json({ error: "Booking not found" });
    }

    const booking = rows[0];
    console.log("Confirm-page booking status", {
      booking_id,
      booking_status: booking.booking_status,
      expires_at: booking.expires_at,
    });

    if (booking.booking_status === "confirmed") {
      await connection.rollback();
      return res.status(200).json({ booking_id, status: "confirmed" });
    }

    if (booking.booking_status !== "pending") {
      await connection.rollback();
      return res.status(409).json({ error: "Booking is not pending" });
    }

    const [updateResult] = await connection.execute(
      `
      UPDATE turf_booking
      SET booking_status = 'confirmed'
      WHERE booking_id = ? AND booking_status = 'pending' AND expires_at > UTC_TIMESTAMP()
      `,
      [booking_id]
    );

    if (!updateResult.affectedRows) {
      await connection.rollback();
      return res.status(409).json({ error: "Booking expired or not pending" });
    }

    await connection.commit();

    return res.status(200).json({ booking_id, status: "confirmed" });
  } catch (error) {
    await connection.rollback();
    console.error("Booking confirm-page failed:", error);
    return res.status(500).json({ error: "Failed to confirm booking" });
  } finally {
    connection.release();
  }
});

router.post("/expire", async (req, res) => {
  const connection = await db.getConnection();
  try {
    const { booking_id } = req.body || {};

    if (!booking_id) {
      return res.status(400).json({ error: "booking_id is required" });
    }

    await connection.beginTransaction();

    const [result] = await connection.execute(
      `
      UPDATE turf_booking
      SET booking_status = 'expired'
      WHERE booking_id = ? AND booking_status = 'pending' AND expires_at <= UTC_TIMESTAMP()
      `,
      [booking_id]
    );

    if (!result.affectedRows) {
      await connection.rollback();
      return res.status(409).json({ error: "Booking not eligible for expiry" });
    }

    await connection.commit();
    return res.status(200).json({ booking_id, status: "expired" });
  } catch (error) {
    await connection.rollback();
    console.error("Booking expire failed:", error);
    return res.status(500).json({ error: "Failed to expire booking" });
  } finally {
    connection.release();
  }
});

module.exports = router;
