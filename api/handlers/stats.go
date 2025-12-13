package handlers

import (
	"encoding/json"
	"log"
	"net/http"

	"github.com/przant/c3-lego-analytics/config"
	"github.com/przant/c3-lego-analytics/models"
)

// StatsHandler handles overall statistics requests
func StatsHandler(db *config.Database) http.HandlerFunc {
	return func(w http.ResponseWriter, r *http.Request) {
		w.Header().Set("Content-Type", "application/json")

		var stats models.Stats

		// Query all statistics in parallel would be more efficient,
		// but for simplicity, we'll do sequential queries

		// Total colors
		err := db.DB.QueryRow("SELECT COUNT(*) FROM lego_colors").Scan(&stats.TotalColors)
		if err != nil {
			log.Printf("Error querying total colors: %v", err)
			http.Error(w, "Database error", http.StatusInternalServerError)
			return
		}

		// Total themes
		err = db.DB.QueryRow("SELECT COUNT(*) FROM lego_themes").Scan(&stats.TotalThemes)
		if err != nil {
			log.Printf("Error querying total themes: %v", err)
			http.Error(w, "Database error", http.StatusInternalServerError)
			return
		}

		// Total sets
		err = db.DB.QueryRow("SELECT COUNT(*) FROM lego_sets").Scan(&stats.TotalSets)
		if err != nil {
			log.Printf("Error querying total sets: %v", err)
			http.Error(w, "Database error", http.StatusInternalServerError)
			return
		}

		// Total parts (distinct)
		err = db.DB.QueryRow("SELECT COUNT(DISTINCT part_num) FROM lego_parts").Scan(&stats.TotalParts)
		if err != nil {
			log.Printf("Error querying total parts: %v", err)
			http.Error(w, "Database error", http.StatusInternalServerError)
			return
		}

		// Earliest year
		err = db.DB.QueryRow("SELECT MIN(year) FROM lego_sets WHERE year IS NOT NULL").Scan(&stats.EarliestYear)
		if err != nil {
			log.Printf("Error querying earliest year: %v", err)
			http.Error(w, "Database error", http.StatusInternalServerError)
			return
		}

		// Latest year
		err = db.DB.QueryRow("SELECT MAX(year) FROM lego_sets WHERE year IS NOT NULL").Scan(&stats.LatestYear)
		if err != nil {
			log.Printf("Error querying latest year: %v", err)
			http.Error(w, "Database error", http.StatusInternalServerError)
			return
		}

		// Average parts per set
		err = db.DB.QueryRow("SELECT AVG(num_parts) FROM lego_sets WHERE num_parts IS NOT NULL").Scan(&stats.AvgPartsPerSet)
		if err != nil {
			log.Printf("Error querying average parts: %v", err)
			http.Error(w, "Database error", http.StatusInternalServerError)
			return
		}

		w.WriteHeader(http.StatusOK)
		json.NewEncoder(w).Encode(stats)
	}
}
