const express = require("express");
const mongoose = require("mongoose");
const cors = require("cors");
const dotenv = require("dotenv");

dotenv.config();

const app = express();
const PORT = process.env.PORT || 3002;

let isApplicationStarted = false;
let server;

// Middleware
app.use(cors());
app.use(express.json());

// Routes
app.use("/api/products", require("./routes/products"));
app.use("/api/categories", require("./routes/categories"));

// Health checks

// Startup probe
app.get("/health/startup", (req, res) => {
  if (!isApplicationStarted) {
    return res.status(503).json({
      status: "starting",
    });
  }

  return res.status(200).json({
    status: "started",
  });
});

// Liveness probe
app.get("/health/live", (req, res) => {
  return res.status(200).json({
    status: "alive",
  });
});

// Readiness probe
app.get("/health/ready", (req, res) => {
  const isDatabaseConnected = mongoose.connection.readyState === 1;

  if (!isApplicationStarted || !isDatabaseConnected) {
    return res.status(503).json({
      status: "not ready",
      database: isDatabaseConnected ? "connected" : "disconnected",
    });
  }

  return res.status(200).json({
    status: "ready",
    database: "connected",
  });
});

// MongoDB connection with retry
const connectWithRetry = async (retries = 5) => {
  for (let attempt = 1; attempt <= retries; attempt++) {
    try {
      await mongoose.connect(process.env.MONGODB_URI);

      console.log("MongoDB connected successfully");
      return;
    } catch (error) {
      console.error(
        `MongoDB connection attempt ${attempt}/${retries} failed:`,
        error.message,
      );

      if (attempt === retries) {
        throw error;
      }

      const delay = Math.min(1000 * 2 ** (attempt - 1), 10000);

      console.log(`Retrying MongoDB connection in ${delay / 1000}s...`);

      await new Promise((resolve) => setTimeout(resolve, delay));
    }
  }
};

// Start application
const startServer = async () => {
  try {
    if (!process.env.MONGODB_URI) {
      throw new Error("MONGODB_URI is not configured");
    }

    await connectWithRetry();

    server = app.listen(PORT, "0.0.0.0", () => {
      isApplicationStarted = true;
      console.log(`Product Service running on port ${PORT}`);
    });

    server.on("error", (error) => {
      console.error("HTTP server error:", error);
      process.exit(1);
    });
  } catch (error) {
    console.error("Unable to start Product Service:", error.message);
    process.exit(1);
  }
};

// Graceful shutdown
const shutdown = async (signal) => {
  console.log(`${signal} received. Shutting down Product Service...`);

  isApplicationStarted = false;

  if (server) {
    server.close(async () => {
      try {
        await mongoose.connection.close();
        console.log("MongoDB connection closed");
        process.exit(0);
      } catch (error) {
        console.error("Shutdown error:", error);
        process.exit(1);
      }
    });
  } else {
    process.exit(0);
  }
};

process.on("SIGTERM", () => shutdown("SIGTERM"));
process.on("SIGINT", () => shutdown("SIGINT"));

startServer();
