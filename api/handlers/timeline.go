package handlers

import (
	"encoding/json"
	"log"
	"net/http"

	"github.com/przant/c3-lego-analytics/config"
	"github.com/przant/c3-lego-analytics/models"
)

// TimelineHandler handles sets timeline requests
func TimelineHandler(db *config.Database) http.HandlerFunc {
	return func(w http.ResponseWriter, r *http.Request) {
		w.Header().Set("Content-Type", "application/json")

		query := `
			SELECT year, COUNT(*) as set_count
			FROM lego_sets
			WHERE year IS NOT NULL
			GROUP BY year
			ORDER BY year DESC
		`

		rows, err := db.DB.Query(query)
		if err != nil {
			log.Printf("Error querying timeline: %v", err)
			http.Error(w, "Database error", http.StatusInternalServerError)
			return
		}
		defer rows.Close()

		var timeline []models.SetTimeline
		for rows.Next() {
			var item models.SetTimeline
			err := rows.Scan(&item.Year, &item.SetCount)
			if err != nil {
				log.Printf("Error scanning timeline row: %v", err)
				http.Error(w, "Database error", http.StatusInternalServerError)
				return
			}
			timeline = append(timeline, item)
		}

		if err = rows.Err(); err != nil {
			log.Printf("Error iterating timeline rows: %v", err)
			http.Error(w, "Database error", http.StatusInternalServerError)
			return
		}

		w.WriteHeader(http.StatusOK)
		json.NewEncoder(w).Encode(timeline)
	}
}
