package models

// SetTimeline represents yearly set counts
type SetTimeline struct {
	Year     int `json:"year"`
	SetCount int `json:"set_count"`
}
