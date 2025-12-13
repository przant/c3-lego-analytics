package models

// Stats represents overall database statistics
type Stats struct {
	TotalColors    int     `json:"total_colors"`
	TotalThemes    int     `json:"total_themes"`
	TotalSets      int     `json:"total_sets"`
	TotalParts     int     `json:"total_parts"`
	EarliestYear   int     `json:"earliest_year"`
	LatestYear     int     `json:"latest_year"`
	AvgPartsPerSet float64 `json:"average_parts_per_set"`
}

// HealthStatus represents API health check response
type HealthStatus struct {
	Status   string `json:"status"`
	Database string `json:"database"`
	Version  string `json:"version,omitempty"`
	Error    string `json:"error,omitempty"`
}
