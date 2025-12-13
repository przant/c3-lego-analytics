package handlers

import (
	"encoding/json"
	"log"
	"net/http"

	"github.com/przant/c3-lego-analytics/config"
	"github.com/przant/c3-lego-analytics/models"
)

// ThemesHandler handles themes list requests
func ThemesHandler(db *config.Database) http.HandlerFunc {
	return func(w http.ResponseWriter, r *http.Request) {
		w.Header().Set("Content-Type", "application/json")

		query := `
			SELECT t.id, t.name, COUNT(s.set_num) as set_count
			FROM lego_themes t
			LEFT JOIN lego_sets s ON s.theme_id = t.id
			GROUP BY t.id, t.name
			ORDER BY set_count DESC
			LIMIT 50
		`

		rows, err := db.DB.Query(query)
		if err != nil {
			log.Printf("Error querying themes: %v", err)
			http.Error(w, "Database error", http.StatusInternalServerError)
			return
		}
		defer rows.Close()

		var themes []models.Theme
		for rows.Next() {
			var theme models.Theme
			err := rows.Scan(&theme.ID, &theme.Name, &theme.SetCount)
			if err != nil {
				log.Printf("Error scanning theme row: %v", err)
				http.Error(w, "Database error", http.StatusInternalServerError)
				return
			}
			themes = append(themes, theme)
		}

		if err = rows.Err(); err != nil {
			log.Printf("Error iterating theme rows: %v", err)
			http.Error(w, "Database error", http.StatusInternalServerError)
			return
		}

		w.WriteHeader(http.StatusOK)
		json.NewEncoder(w).Encode(themes)
	}
}
