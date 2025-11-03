package routes

import (
	"github.com/gin-gonic/gin"
)

func SetupTestRoute(r *gin.Engine) {
	r.GET("/test", func(c *gin.Context) {
		c.JSON(200, gin.H{"message": "I work!"})
	})
}
