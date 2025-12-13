package models

// Color represents a Lego color with usage statistics
type Color struct {
	Name       string `json:"name"`
	RGB        string `json:"rgb"`
	UsageCount int    `json:"usage_count"`
}
