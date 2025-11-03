package main

import (
	"chans-trmnl-server/routes"

	"github.com/gin-gonic/gin"
	"github.com/prometheus/client_golang/prometheus"
)

// CustomCounter is defined here and passed to setup functions
var CustomCounter *prometheus.CounterVec

func SetupPrometheus(r *gin.Engine, counter *prometheus.CounterVec) {
	prometheus.MustRegister(counter)
	r.Use(func(c *gin.Context) {
		c.Next()
		counter.WithLabelValues(c.Request.Method, c.Request.URL.Path).Inc()
	})
}

func main() {
	r := gin.Default()

	// Define and set up custom counter
	CustomCounter = prometheus.NewCounterVec(
		prometheus.CounterOpts{
			Name: "myapp_requests_total",
			Help: "Total number of requests to myapp",
		},
		[]string{"method", "endpoint"},
	)

	// Set up Prometheus metrics and middleware
	SetupPrometheus(r, CustomCounter)

	// Set up routes, passing the counter
	routes.SetupRoutes(r, CustomCounter)

	r.Run(":10802")
}
