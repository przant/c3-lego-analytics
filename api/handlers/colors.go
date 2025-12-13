package handlers

import (
	"encoding/json"
	"log"
	"net/http"

	"github.com/przant/c3-lego-analytics/config"
	"github.com/przant/c3-lego-analytics/models"
)

// ColorsHandler handles color distribution requests
func ColorsHandler(db *config.Database) http.HandlerFunc {
	return func(w http.ResponseWriter, r *http.Request) {
		w.Header().Set("Content-Type", "application/json")

		query := `
			SELECT c.name, c.rgb, COUNT(*) as usage_count
			FROM lego_colors c
			JOIN lego_inventory_parts ip ON c.id = ip.color_id
			GROUP BY c.id, c.name, c.rgb
			ORDER BY usage_count DESC
			LIMIT 20
		`

		rows, err := db.DB.Query(query)
		if err != nil {
			log.Printf("Error querying color distribution: %v", err)
			http.Error(w, "Database error", http.StatusInternalServerError)
			return
		}
		defer rows.Close()

		var colors []models.Color
		for rows.Next() {
			var color models.Color
			err := rows.Scan(&color.Name, &color.RGB, &color.UsageCount)
			if err != nil {
				log.Printf("Error scanning color row: %v", err)
				http.Error(w, "Database error", http.StatusInternalServerError)
				return
			}
			colors = append(colors, color)
		}

		if err = rows.Err(); err != nil {
			log.Printf("Error iterating color rows: %v", err)
			http.Error(w, "Database error", http.StatusInternalServerError)
			return
		}

		w.WriteHeader(http.StatusOK)
		json.NewEncoder(w).Encode(colors)
	}
}
