// Helper to load .env file if dotenv is available
// This is used by scripts that need environment variables
try {
    require('dotenv').config();
} catch (e) {
    // dotenv not available, use environment variables directly
}

