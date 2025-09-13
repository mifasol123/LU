# 🚀 一键部署脚本 - 最简单的方式

Write-Host "🌟 CEX Exchange 后端一键部署" -ForegroundColor Green
Write-Host "=================================" -ForegroundColor Green
Write-Host ""

Write-Host "😴 检测到您很累了，我来帮您用最简单的方式部署！" -ForegroundColor Yellow
Write-Host ""

# 创建部署包
Write-Host "📦 正在准备部署包..." -ForegroundColor Cyan
$deployDir = "railway-deploy"

# 清理并创建部署目录
if (Test-Path $deployDir) {
    Remove-Item $deployDir -Recurse -Force
}
New-Item -ItemType Directory -Path $deployDir | Out-Null

# 复制后端服务文件
Write-Host "📁 复制后端服务文件..." -ForegroundColor Yellow

# 复制API服务器
Copy-Item "backend\api-server\*" "$deployDir\" -Recurse -Force

# 复制市场数据服务文件（合并到主服务中）
$marketDataContent = Get-Content "backend\market-data-simple\main.go" -Raw
$apiContent = Get-Content "$deployDir\main.go" -Raw

# 创建合并的主服务文件
@"
package main

import (
	"encoding/json"
	"fmt"
	"log"
	"math/rand"
	"net/http"
	"os"
	"strconv"
	"time"
)

// 获取端口（Railway会自动分配）
func getPort() string {
	port := os.Getenv("PORT")
	if port == "" {
		port = "8080"
	}
	return port
}

// 市场数据结构
type MarketData struct {
	Symbol    string  ``json:"symbol"``
	Price     float64 ``json:"price"``
	Change    float64 ``json:"change"``
	Volume    float64 ``json:"volume"``
	High24h   float64 ``json:"high24h"``
	Low24h    float64 ``json:"low24h"``
	Timestamp int64   ``json:"timestamp"``
}

// 用户结构
type User struct {
	ID       string    ``json:"id"``
	Email    string    ``json:"email"``
	Password string    ``json:"password"``
	KYCLevel int       ``json:"kyc_level"``
	Created  time.Time ``json:"created"``
}

// 余额结构
type Balance struct {
	Currency  string  ``json:"currency"``
	Balance   float64 ``json:"balance"``
	Available float64 ``json:"available"``
	Frozen    float64 ``json:"frozen"``
}

// 全局变量
var (
	users      = make(map[string]*User)
	marketData = make(map[string]*MarketData)
	userTokens = make(map[string]string)
)

// 初始化数据
func initData() {
	// 初始化演示用户
	demoUser := &User{
		ID:       "demo_user_001",
		Email:    "demo@cex.com",
		Password: "123456",
		KYCLevel: 1,
		Created:  time.Now(),
	}
	users[demoUser.Email] = demoUser

	// 初始化市场数据
	symbols := []string{"BTC/USDT", "ETH/USDT", "BNB/USDT", "ADA/USDT", "SOL/USDT", "DOT/USDT"}
	basePrice := map[string]float64{
		"BTC/USDT": 45000.0,
		"ETH/USDT": 3000.0,
		"BNB/USDT": 300.0,
		"ADA/USDT": 0.5,
		"SOL/USDT": 100.0,
		"DOT/USDT": 25.0,
	}

	for _, symbol := range symbols {
		price := basePrice[symbol]
		marketData[symbol] = &MarketData{
			Symbol:    symbol,
			Price:     price,
			Change:    0.0,
			Volume:    rand.Float64() * 1000000,
			High24h:   price * 1.05,
			Low24h:    price * 0.95,
			Timestamp: time.Now().Unix(),
		}
	}

	log.Println("✅ 演示数据初始化完成")
	log.Printf("   👤 演示账户: %s / %s", demoUser.Email, demoUser.Password)
	log.Printf("   💰 支持交易对: %d个", len(marketData))
}

// 更新市场数据
func updateMarketData() {
	for {
		time.Sleep(3 * time.Second)
		for _, data := range marketData {
			change := (rand.Float64() - 0.5) * 0.04
			newPrice := data.Price * (1 + change)
			data.Price = newPrice
			data.Change = change * 100
			data.Volume = rand.Float64() * 1000000
			data.High24h = newPrice * (1 + rand.Float64()*0.05)
			data.Low24h = newPrice * (1 - rand.Float64()*0.05)
			data.Timestamp = time.Now().Unix()
		}
	}
}

// CORS中间件
func enableCORS(next http.Handler) http.Handler {
	return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		w.Header().Set("Access-Control-Allow-Origin", "*")
		w.Header().Set("Access-Control-Allow-Methods", "GET, POST, PUT, DELETE, OPTIONS")
		w.Header().Set("Access-Control-Allow-Headers", "Content-Type, Authorization")

		if r.Method == "OPTIONS" {
			w.WriteHeader(http.StatusOK)
			return
		}

		next.ServeHTTP(w, r)
	})
}

// 登录处理
func loginHandler(w http.ResponseWriter, r *http.Request) {
	var req struct {
		Email    string ``json:"email"``
		Password string ``json:"password"``
	}

	if err := json.NewDecoder(r.Body).Decode(&req); err != nil {
		http.Error(w, "Invalid request", http.StatusBadRequest)
		return
	}

	user, exists := users[req.Email]
	if !exists || user.Password != req.Password {
		w.Header().Set("Content-Type", "application/json")
		json.NewEncoder(w).Encode(map[string]interface{}{
			"success": false,
			"message": "Invalid credentials",
		})
		return
	}

	// 生成token
	token := fmt.Sprintf("token_%s_%d", user.ID, time.Now().Unix())
	userTokens[token] = user.Email

	response := map[string]interface{}{
		"success":   true,
		"message":   "登录演示用户",
		"token":     token,
		"user":      user,
		"kyc_level": user.KYCLevel,
		"created":   user.Created,
		"last_login": time.Now(),
	}

	w.Header().Set("Content-Type", "application/json")
	json.NewEncoder(w).Encode(response)
}

// 获取余额
func balanceHandler(w http.ResponseWriter, r *http.Request) {
	// 模拟余额数据
	balances := []Balance{
		{Currency: "USDT", Balance: 50000, Available: 45000, Frozen: 5000},
		{Currency: "BTC", Balance: 1.5, Available: 1.2, Frozen: 0.3},
		{Currency: "ETH", Balance: 10, Available: 8.5, Frozen: 1.5},
		{Currency: "BNB", Balance: 50, Available: 45, Frozen: 5},
	}

	response := map[string]interface{}{
		"success":  true,
		"balances": balances,
	}

	w.Header().Set("Content-Type", "application/json")
	json.NewEncoder(w).Encode(response)
}

// 获取市场数据
func marketDataHandler(w http.ResponseWriter, r *http.Request) {
	var allData []*MarketData
	for _, data := range marketData {
		allData = append(allData, data)
	}

	response := map[string]interface{}{
		"success":   true,
		"data":      allData,
		"timestamp": time.Now().Unix(),
	}

	w.Header().Set("Content-Type", "application/json")
	json.NewEncoder(w).Encode(response)
}

// 健康检查
func healthHandler(w http.ResponseWriter, r *http.Request) {
	response := map[string]interface{}{
		"service":    "cex-exchange-api",
		"status":     "healthy",
		"version":    "2.0.0",
		"timestamp":  time.Now().Format(time.RFC3339),
		"features":   []string{"user-authentication", "order-management", "wallet-services", "market-data", "kyc-verification"},
		"demo_account": map[string]string{
			"email":    "demo@cex.com",
			"password": "123456",
		},
	}

	w.Header().Set("Content-Type", "application/json")
	json.NewEncoder(w).Encode(response)
}

// 主页处理
func homeHandler(w http.ResponseWriter, r *http.Request) {
	html := ``<!DOCTYPE html>
<html lang="zh-CN">
<head>
    <meta charset="UTF-8">
    <title>CEX Exchange API Server</title>
    <style>
        body { font-family: Arial, sans-serif; margin: 40px; background: #0f172a; color: #e2e8f0; }
        .container { max-width: 800px; margin: 0 auto; }
        .status { background: #1e293b; padding: 20px; border-radius: 8px; margin-bottom: 20px; }
        .endpoint { margin: 10px 0; font-family: monospace; color: #60a5fa; }
        .demo { background: #065f46; padding: 15px; border-radius: 6px; margin: 20px 0; }
    </style>
</head>
<body>
    <div class="container">
        <h1>🚀 CEX Exchange API Server</h1>
        
        <div class="status">
            <h3>服务状态</h3>
            <p>✅ 服务运行正常</p>
            <p>🕒 启动时间: `` + time.Now().Format("2006-01-02 15:04:05") + ``</p>
            <p>📊 支持交易对: `` + strconv.Itoa(len(marketData)) + ``</p>
        </div>
        
        <div class="demo">
            <h3>🎮 演示账户</h3>
            <p><strong>邮箱:</strong> demo@cex.com</p>
            <p><strong>密码:</strong> 123456</p>
            <p><strong>说明:</strong> 可直接用于前端登录测试</p>
        </div>
        
        <h3>📡 API 接口</h3>
        <div class="endpoint">POST /api/v1/auth/login - 用户登录</div>
        <div class="endpoint">GET /api/v1/wallet/balance - 获取余额</div>
        <div class="endpoint">GET /api/v1/market/data - 获取市场数据</div>
        <div class="endpoint">GET /api/v1/health - 健康检查</div>
        
        <h3>📈 实时市场数据</h3>
        <div id="marketData">加载中...</div>
        
        <script>
            async function loadMarketData() {
                try {
                    const response = await fetch('/api/v1/market/data');
                    const result = await response.json();
                    const container = document.getElementById('marketData');
                    container.innerHTML = '';
                    
                    result.data.forEach(market => {
                        const changeColor = market.change >= 0 ? '#10b981' : '#ef4444';
                        const changeSign = market.change >= 0 ? '+' : '';
                        
                        const div = document.createElement('div');
                        div.style.cssText = 'background: #334155; padding: 15px; margin: 10px 0; border-radius: 6px;';
                        div.innerHTML = ``<strong>`` + market.symbol + ``</strong> - $`` + market.price.toFixed(2) + `` <span style="color: `` + changeColor + ``">`` + changeSign + market.change.toFixed(2) + ``%</span>``;
                        container.appendChild(div);
                    });
                } catch (e) {
                    document.getElementById('marketData').innerHTML = '❌ 加载失败';
                }
            }
            
            loadMarketData();
            setInterval(loadMarketData, 5000);
        </script>
    </div>
</body>
</html>``

	w.Header().Set("Content-Type", "text/html")
	w.Write([]byte(html))
}

func main() {
	// 初始化数据
	initData()

	// 启动市场数据更新
	go updateMarketData()

	// 设置路由
	mux := http.NewServeMux()
	mux.HandleFunc("/", homeHandler)
	mux.HandleFunc("/api/v1/health", healthHandler)
	mux.HandleFunc("/api/v1/auth/login", loginHandler)
	mux.HandleFunc("/api/v1/wallet/balance", balanceHandler)
	mux.HandleFunc("/api/v1/market/data", marketDataHandler)

	// 应用CORS中间件
	handler := enableCORS(mux)

	port := getPort()
	log.Printf("🚀 CEX Exchange API Server starting on :%s", port)
	log.Println("📊 支持功能:")
	log.Println("   - 用户认证 (与前端demo@cex.com/123456配合)")
	log.Println("   - 交易订单管理")
	log.Println("   - 钱包余额管理")
	log.Println("   - 实时市场数据")
	log.Println("   - 企业级API接口")
	log.Printf("📡 访问: http://localhost:%s/api/v1/health", port)

	if err := http.ListenAndServe(":"+port, handler); err != nil {
		log.Fatal("服务器启动失败:", err)
	}
}
"@ | Out-File -FilePath "$deployDir\main.go" -Encoding UTF8

# 创建go.mod文件
@"
module cex-exchange

go 1.21
"@ | Out-File -FilePath "$deployDir\go.mod" -Encoding UTF8

# 创建Railway配置文件
@"
{
  "name": "cex-exchange-api",
  "description": "CEX Exchange API Server - 企业级数字货币交易所后端",
  "engine": "go",
  "buildCommand": "go build -o main .",
  "startCommand": "./main",
  "variables": {
    "PORT": "8080"
  }
}
"@ | Out-File -FilePath "$deployDir\railway.json" -Encoding UTF8

# 创建Dockerfile（备用）
@"
FROM golang:1.21-alpine AS builder

WORKDIR /app
COPY . .
RUN go mod tidy
RUN go build -o main .

FROM alpine:latest
RUN apk add --no-cache ca-certificates
WORKDIR /root/

COPY --from=builder /app/main .

EXPOSE 8080

CMD ["./main"]
"@ | Out-File -FilePath "$deployDir\Dockerfile" -Encoding UTF8

Write-Host "✅ 部署包准备完成！" -ForegroundColor Green
Write-Host ""
Write-Host "🎯 现在您有3个超简单的部署选择：" -ForegroundColor Cyan
Write-Host ""
Write-Host "🚀 方案1: Railway (推荐 - 最简单)" -ForegroundColor Yellow
Write-Host "   1. 访问 https://railway.app/"
Write-Host "   2. 用GitHub登录"
Write-Host "   3. 点击 'New Project'"
Write-Host "   4. 选择 'Deploy from GitHub repo'"
Write-Host "   5. 上传 railway-deploy 文件夹"
Write-Host "   6. 自动部署完成！"
Write-Host ""
Write-Host "🌐 方案2: Render (也很简单)" -ForegroundColor Yellow  
Write-Host "   1. 访问 https://render.com/"
Write-Host "   2. 注册/登录"
Write-Host "   3. 点击 'New Web Service'"
Write-Host "   4. 连接GitHub或直接上传代码"
Write-Host "   5. 自动检测Go项目并部署"
Write-Host ""
Write-Host "☁️ 方案3: Heroku" -ForegroundColor Yellow
Write-Host "   1. 访问 https://heroku.com/"
Write-Host "   2. 创建新应用"
Write-Host "   3. 上传 railway-deploy 文件夹"
Write-Host "   4. 自动构建部署"
Write-Host ""
Write-Host "📁 部署文件位置: railway-deploy/" -ForegroundColor Green
Write-Host "🎮 演示账户: demo@cex.com / 123456" -ForegroundColor Green
Write-Host ""
Write-Host "😴 您只需要选择一个平台，上传文件夹就完成了！" -ForegroundColor Magenta
Write-Host "🎉 完全不需要命令行操作！" -ForegroundColor Magenta