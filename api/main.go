package main

import (
	"log"
	"net/http"
	"os"

	"github.com/gorilla/mux"
	"github.com/przant/c3-lego-analytics/config"
	"github.com/przant/c3-lego-analytics/handlers"
	"github.com/rs/cors"
)

func main() {
	// Connect to database
	db, err := config.ConnectDB()
	if err != nil {
		log.Fatalf("Failed to connect to database: %v", err)
	}
	defer db.Close()

	// Create router
	router := mux.NewRouter()

	// Register routes
	router.HandleFunc("/health", handlers.HealthHandler(db)).Methods("GET")
	router.HandleFunc("/api/stats", handlers.StatsHandler(db)).Methods("GET")
	router.HandleFunc("/api/colors/distribution", handlers.ColorsHandler(db)).Methods("GET")
	router.HandleFunc("/api/themes", handlers.ThemesHandler(db)).Methods("GET")
	router.HandleFunc("/api/sets/timeline", handlers.TimelineHandler(db)).Methods("GET")

	// Configure CORS
	corsHandler := cors.New(cors.Options{
		AllowedOrigins: []string{
			"http://localhost:3000", // React dev server
			"http://localhost:8080", // Self
		},
		AllowedMethods: []string{"GET", "POST", "OPTIONS"},
		AllowedHeaders: []string{"Content-Type"},
	}).Handler(router)

	// Get port from environment or default to 8080
	port := os.Getenv("PORT")
	if port == "" {
		port = "8080"
	}

	// Start server
	log.Printf("Starting API server on port %s...", port)
	if err := http.ListenAndServe(":"+port, corsHandler); err != nil {
		log.Fatalf("Server failed to start: %v", err)
	}
}
