package models

// Theme represents a Lego theme with set count
type Theme struct {
	ID       int    `json:"id"`
	Name     string `json:"name"`
	SetCount int    `json:"set_count"`
}
