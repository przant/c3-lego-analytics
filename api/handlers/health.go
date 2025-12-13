package handlers

import (
	"encoding/json"
	"net/http"

	"github.com/przant/c3-lego-analytics/config"
	"github.com/przant/c3-lego-analytics/models"
)

// HealthHandler handles health check requests
func HealthHandler(db *config.Database) http.HandlerFunc {
	return func(w http.ResponseWriter, r *http.Request) {
		w.Header().Set("Content-Type", "application/json")

		// Check database connectivity
		err := db.HealthCheck()

		if err != nil {
			w.WriteHeader(http.StatusServiceUnavailable)
			json.NewEncoder(w).Encode(models.HealthStatus{
				Status:   "unhealthy",
				Database: "disconnected",
				Error:    err.Error(),
			})
			return
		}

		w.WriteHeader(http.StatusOK)
		json.NewEncoder(w).Encode(models.HealthStatus{
			Status:   "healthy",
			Database: "connected",
			Version:  "1.0",
		})
	}
}
