package config

import (
	"database/sql"
	"fmt"
	"log"
	"os"
	"time"

	_ "github.com/lib/pq"
)

// Database holds the database connection
type Database struct {
	DB *sql.DB
}

// ConnectDB establishes database connection with retry logic
func ConnectDB() (*Database, error) {
	host := os.Getenv("DB_HOST")
	port := os.Getenv("DB_PORT")
	user := os.Getenv("POSTGRES_USER")
	password := os.Getenv("POSTGRES_PASSWORD")
	dbname := os.Getenv("POSTGRES_DB")

	// Debug: Log what we're reading from environment
	log.Printf("Environment variables:")
	log.Printf("  DB_HOST: %s", host)
	log.Printf("  DB_PORT: %s", port)
	log.Printf("  POSTGRES_USER: %s", user)
	log.Printf("  POSTGRES_DB: %s", dbname)
	log.Printf("  POSTGRES_PASSWORD: %s", maskPassword(password))

	// Build connection string
	connStr := fmt.Sprintf("host=%s port=%s user=%s password=%s dbname=%s sslmode=disable",
		host, port, user, password, dbname)

	// Retry connection up to 60 seconds
	var db *sql.DB
	var err error
	maxRetries := 12
	retryDelay := 5 * time.Second

	log.Printf("Attempting to connect to database at %s:%s...", host, port)

	for i := 0; i < maxRetries; i++ {
		db, err = sql.Open("postgres", connStr)
		if err != nil {
			log.Printf("Attempt %d/%d: Failed to open connection: %v", i+1, maxRetries, err)
			time.Sleep(retryDelay)
			continue
		}

		// Test the connection
		err = db.Ping()
		if err == nil {
			log.Println("Successfully connected to database!")
			break
		}

		log.Printf("Attempt %d/%d: Failed to ping database: %v", i+1, maxRetries, err)
		db.Close()
		time.Sleep(retryDelay)
	}

	if err != nil {
		return nil, fmt.Errorf("failed to connect to database after %d attempts: %w", maxRetries, err)
	}

	// Configure connection pool
	db.SetMaxOpenConns(25)
	db.SetMaxIdleConns(5)
	db.SetConnMaxLifetime(5 * time.Minute)

	return &Database{DB: db}, nil
}

// Close closes the database connection
func (d *Database) Close() error {
	return d.DB.Close()
}

// HealthCheck verifies database connectivity
func (d *Database) HealthCheck() error {
	return d.DB.Ping()
}

// maskPassword masks password for logging (show first 2 chars + ***)
func maskPassword(pwd string) string {
	if len(pwd) == 0 {
		return "(empty)"
	}
	if len(pwd) <= 2 {
		return "***"
	}
	return pwd[:2] + "***"
}
