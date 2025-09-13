#!/bin/bash

# CEX Exchange 一键部署到Railway脚本
# 使用方法: ./deploy-to-railway.sh

set -e

echo "🚀 CEX Exchange 一键部署开始..."

# 检查是否安装了必要工具
check_requirements() {
    echo "📋 检查环境依赖..."
    
    if ! command -v git &> /dev/null; then
        echo "❌ Git 未安装，请先安装 Git"
        exit 1
    fi
    
    if ! command -v curl &> /dev/null; then
        echo "❌ curl 未安装，请先安装 curl"
        exit 1
    fi
    
    echo "✅ 环境检查通过"
}

# 安装Railway CLI
install_railway_cli() {
    echo "📦 安装 Railway CLI..."
    
    if command -v railway &> /dev/null; then
        echo "✅ Railway CLI 已安装"
        return
    fi
    
    # Windows
    if [[ "$OSTYPE" == "msys" || "$OSTYPE" == "cygwin" ]]; then
        curl -fsSL https://railway.app/install.sh | sh
    # macOS/Linux
    else
        curl -fsSL https://railway.app/install.sh | sh
    fi
    
    echo "✅ Railway CLI 安装完成"
}

# 创建后端代码
create_backend_code() {
    echo "💻 创建后端代码..."
    
    mkdir -p backend
    
    # 创建 main.go
    cat > backend/main.go << 'EOF'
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
	log.Printf("📊 Health check: http://localhost:%s/api/v1/health", port)
	log.Fatal(http.ListenAndServe(":"+port, c.Handler(r)))
}

func healthHandler(w http.ResponseWriter, r *http.Request) {
	w.Header().Set("Content-Type", "application/json")
	json.NewEncoder(w).Encode(map[string]interface{}{
		"status":    "healthy",
		"service":   "cex-exchange-api",
		"version":   "1.0.0",
		"timestamp": time.Now(),
		"features": []string{
			"order-management",
			"balance-tracking", 
			"market-data",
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
		http.Error(w, "Invalid request", http.StatusBadRequest)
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
EOF

    # 创建 go.mod
    cat > backend/go.mod << 'EOF'
module cex-exchange-api

go 1.21

require (
	github.com/gorilla/mux v1.8.1
	github.com/rs/cors v1.10.1
)
EOF

    # 创建 Dockerfile
    cat > backend/Dockerfile << 'EOF'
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
EOF

    echo "✅ 后端代码创建完成"
}

# 推送到GitHub
push_to_github() {
    echo "📤 推送代码到GitHub..."
    
    git add .
    git commit -m "Add backend API for Railway deployment" || echo "No changes to commit"
    git push origin main
    
    echo "✅ 代码推送完成"
}

# 部署到Railway
deploy_to_railway() {
    echo "🚀 开始Railway部署..."
    
    # 登录Railway
    echo "请在浏览器中完成Railway登录..."
    railway login
    
    # 创建项目
    railway new
    
    # 连接GitHub仓库
    echo "连接GitHub仓库..."
    railway connect
    
    # 设置环境变量
    railway variables set PORT=8080
    railway variables set GO_ENV=production
    
    # 部署
    echo "开始部署..."
    railway up
    
    echo "✅ Railway部署完成！"
    
    # 获取部署URL
    railway status
}

# 主函数
main() {
    echo "🎯 CEX Exchange 自动部署脚本"
    echo "================================"
    
    check_requirements
    install_railway_cli
    create_backend_code
    push_to_github
    deploy_to_railway
    
    echo ""
    echo "🎉 部署完成！"
    echo "📊 后端API已部署到Railway"
    echo "🌐 前端已部署到GitHub Pages: https://mifasol123.github.io/cex-exchange"
    echo ""
    echo "🔗 接下来："
    echo "1. 在Railway仪表板查看部署状态"
    echo "2. 获取API URL并更新前端配置"
    echo "3. 测试完整的前后端功能"
}

# 运行主函数
main "$@"
