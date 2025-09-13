# 🚀 CEX Exchange 后端部署包

## 立即部署到Railway

### 文件1: main.go
```go
package main

import (
	"encoding/json"
	"log"
	"net/http"
	"os"
	"time"

	"github.com/gorilla/mux"
	"github.com/rs/cors"
)

type Order struct {
	ID      string    `json:"id"`
	Symbol  string    `json:"symbol"`
	Side    string    `json:"side"`
	Amount  float64   `json:"amount"`
	Price   float64   `json:"price"`
	Status  string    `json:"status"`
	Created time.Time `json:"created"`
}

type Balance struct {
	USDT float64 `json:"usdt"`
	BTC  float64 `json:"btc"`
	ETH  float64 `json:"eth"`
}

var orders = make(map[string]*Order)
var balance = Balance{USDT: 10000, BTC: 0.5, ETH: 2.0}

func main() {
	r := mux.NewRouter()
	api := r.PathPrefix("/api/v1").Subrouter()
	
	// API路由
	api.HandleFunc("/health", healthHandler).Methods("GET")
	api.HandleFunc("/orders", createOrderHandler).Methods("POST", "OPTIONS")
	api.HandleFunc("/orders", getOrdersHandler).Methods("GET")
	api.HandleFunc("/balance", getBalanceHandler).Methods("GET")
	api.HandleFunc("/market/ticker/{symbol}", getTickerHandler).Methods("GET")
	
	// CORS设置
	c := cors.New(cors.Options{
		AllowedOrigins:   []string{"https://mifasol123.github.io", "*"},
		AllowedMethods:   []string{"GET", "POST", "PUT", "DELETE", "OPTIONS"},
		AllowedHeaders:   []string{"*"},
		AllowCredentials: true,
	})
	
	port := os.Getenv("PORT")
	if port == "" {
		port = "8080"
	}
	
	log.Printf("🚀 CEX Exchange API Server starting on port %s", port)
	log.Printf("📊 Health: http://localhost:%s/api/v1/health", port)
	log.Printf("💰 Balance: http://localhost:%s/api/v1/balance", port)
	log.Printf("📋 Orders: http://localhost:%s/api/v1/orders", port)
	
	log.Fatal(http.ListenAndServe(":"+port, c.Handler(r)))
}

func healthHandler(w http.ResponseWriter, r *http.Request) {
	w.Header().Set("Content-Type", "application/json")
	json.NewEncoder(w).Encode(map[string]interface{}{
		"status":    "healthy",
		"service":   "cex-exchange-api",
		"version":   "1.0.0",
		"timestamp": time.Now(),
		"endpoints": []string{
			"GET /api/v1/health",
			"GET /api/v1/balance", 
			"GET /api/v1/orders",
			"POST /api/v1/orders",
			"GET /api/v1/market/ticker/{symbol}",
		},
	})
}

func createOrderHandler(w http.ResponseWriter, r *http.Request) {
	if r.Method == "OPTIONS" {
		w.WriteHeader(http.StatusOK)
		return
	}
	
	var req struct {
		Symbol string  `json:"symbol"`
		Side   string  `json:"side"`
		Amount float64 `json:"amount"`
		Price  float64 `json:"price"`
	}
	
	if err := json.NewDecoder(r.Body).Decode(&req); err != nil {
		http.Error(w, "Invalid request body", http.StatusBadRequest)
		return
	}
	
	order := &Order{
		ID:      "order_" + time.Now().Format("20060102150405"),
		Symbol:  req.Symbol,
		Side:    req.Side,
		Amount:  req.Amount,
		Price:   req.Price,
		Status:  "pending",
		Created: time.Now(),
	}
	
	orders[order.ID] = order
	
	w.Header().Set("Content-Type", "application/json")
	json.NewEncoder(w).Encode(map[string]interface{}{
		"success": true,
		"message": "Order created successfully",
		"order":   order,
	})
}

func getOrdersHandler(w http.ResponseWriter, r *http.Request) {
	var result []*Order
	for _, order := range orders {
		result = append(result, order)
	}
	
	w.Header().Set("Content-Type", "application/json")
	json.NewEncoder(w).Encode(result)
}

func getBalanceHandler(w http.ResponseWriter, r *http.Request) {
	w.Header().Set("Content-Type", "application/json")
	json.NewEncoder(w).Encode(balance)
}

func getTickerHandler(w http.ResponseWriter, r *http.Request) {
	vars := mux.Vars(r)
	symbol := vars["symbol"]
	
	ticker := map[string]interface{}{
		"symbol":      symbol,
		"price":       26543.21,
		"change_24h":  2.45,
		"volume_24h":  123456.78,
		"high_24h":    27100.00,
		"low_24h":     26200.00,
		"timestamp":   time.Now(),
		"source":      "cex-exchange-api",
	}
	
	w.Header().Set("Content-Type", "application/json")
	json.NewEncoder(w).Encode(ticker)
}
```

### 文件2: go.mod
```
module cex-exchange-api

go 1.21

require (
	github.com/gorilla/mux v1.8.1
	github.com/rs/cors v1.10.1
)
```

### 文件3: Dockerfile (可选)
```dockerfile
FROM golang:1.21-alpine AS builder
WORKDIR /app
COPY go.mod go.sum ./
RUN go mod download
COPY . .
RUN CGO_ENABLED=0 GOOS=linux go build -a -installsuffix cgo -o main .

FROM alpine:latest
RUN apk --no-cache add ca-certificates
WORKDIR /root/
COPY --from=builder /app/main .
EXPOSE 8080
CMD ["./main"]
```

## 🎯 部署步骤

### 在Railway中：
1. **选择GitHub Repo**
2. **选择 mifasol123/cex-exchange**
3. **等待自动检测Go项目**
4. **点击Deploy**

### API端点：
- `GET /api/v1/health` - 健康检查
- `GET /api/v1/balance` - 获取余额
- `GET /api/v1/orders` - 获取订单
- `POST /api/v1/orders` - 创建订单
- `GET /api/v1/market/ticker/{symbol}` - 获取行情

## 🔗 部署完成后：
你将获得一个Railway URL，例如：
`https://your-app-name.railway.app`

然后更新前端配置，将API请求指向这个URL。
