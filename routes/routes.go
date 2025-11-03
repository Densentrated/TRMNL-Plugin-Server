package routes

import (
	"github.com/gin-gonic/gin"
	"github.com/prometheus/client_golang/prometheus"
)

func SetupRoutes(r *gin.Engine, counter *prometheus.CounterVec) {
	SetupMetricsRoute(r)
	SetupTestRoute(r)
}
