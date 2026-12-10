import SwiftUI

struct Obstacle: Identifiable {
    let id = UUID()
    var x: CGFloat
    let width: CGFloat
    let height: CGFloat
    let isSpike: Bool
}

struct ContentView: View {
    // Физика и состояние игрока
    @State private var playerY: CGFloat = 0
    @State private var velocityY: CGFloat = 0
    @State private var rotation: Double = 0
    @State private var isGrounded: Bool = true
    
    // Состояние игры
    @State private var obstacles: [Obstacle] = []
    @State private var score: Int = 0
    @State private var highScore: Int = 0
    @State private var isGameOver: Bool = false
    @State private var isStarted: Bool = false
    @State private var gameSpeed: CGFloat = 6.5
    @State private var spawnCooldown: Int = 0
    
    // Параметры сцены
    private let playerSize: CGFloat = 34
    private let gravity: CGFloat = 1.15
    private let jumpForce: CGFloat = -16.5
    private let timer = Timer.publish(every: 1.0 / 60.0, on: .main, in: .common).autoconnect()
    
    var body: some View {
        GeometryReader { geo in
            let groundY = geo.size.height * 0.72
            let playerX = geo.size.width * 0.22
            
            ZStack {
                // Неоновый фон
                LinearGradient(
                    colors: [Color(red: 0.05, green: 0.07, blue: 0.18), Color(red: 0.12, green: 0.04, blue: 0.24)],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .ignoresSafeArea()
                
                // Сетка на фоне для ощущения скорости
                VStack(spacing: 45) {
                    ForEach(0..<10, id: \.self) { _ in
                        Rectangle()
                            .fill(Color.cyan.opacity(0.07))
                            .frame(height: 1)
                    }
                }
                
                // Земля
                VStack(spacing: 0) {
                    Spacer()
                        .frame(height: groundY)
                    
                    Rectangle()
                        .fill(Color.cyan)
                        .frame(height: 3)
                        .shadow(color: .cyan, radius: 6)
                    
                    Rectangle()
                        .fill(Color(red: 0.03, green: 0.04, blue: 0.12))
                        .frame(maxHeight: .infinity)
                }
                .ignoresSafeArea(edges: .bottom)
                
                // Препятствия (шипы и блоки)
                ForEach(obstacles) { obs in
                    if obs.isSpike {
                        TriangleSpike()
                            .fill(Color.pink)
                            .overlay(
                                TriangleSpike()
                                    .stroke(Color.white, lineWidth: 1.5)
                            )
                            .shadow(color: .pink, radius: 6)
                            .frame(width: obs.width, height: obs.height)
                            .position(x: obs.x + obs.width / 2, y: groundY - obs.height / 2)
                    } else {
                        RoundedRectangle(cornerRadius: 4)
                            .fill(Color.purple)
                            .overlay(
                                RoundedRectangle(cornerRadius: 4)
                                    .stroke(Color.cyan, lineWidth: 2)
                            )
                            .shadow(color: .purple, radius: 5)
                            .frame(width: obs.width, height: obs.height)
                            .position(x: obs.x + obs.width / 2, y: groundY - obs.height / 2)
                    }
                }
                
                // Игрок (куб)
                ZStack {
                    RoundedRectangle(cornerRadius: 5)
                        .fill(Color.yellow)
                        .overlay(
                            RoundedRectangle(cornerRadius: 5)
                                .stroke(Color.white, lineWidth: 2)
                        )
                    
                    // Глаза куба
                    HStack(spacing: 6) {
                        Rectangle().fill(Color.black).frame(width: 5, height: 5)
                        Rectangle().fill(Color.black).frame(width: 5, height: 5)
                    }
                    .offset(x: 3, y: -3)
                    
                    Rectangle()
                        .fill(Color.black)
                        .frame(width: 14, height: 4)
                        .offset(x: 3, y: 6)
                }
                .frame(width: playerSize, height: playerSize)
                .shadow(color: .yellow.opacity(0.8), radius: 8)
                .rotationEffect(.degrees(rotation))
                .position(x: playerX + playerSize / 2, y: groundY - playerSize / 2 + playerY)
                
                // Верхняя панель счёта
                VStack {
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("СЧЁТ: \(score)")
                                .font(.system(size: 22, weight: .black, design: .monospaced))
                                .foregroundColor(.white)
                            Text("РЕКОРД: \(highScore)")
                                .font(.system(size: 14, weight: .bold, design: .monospaced))
                                .foregroundColor(.cyan)
                        }
                        Spacer()
                    }
                    .padding(.horizontal, 24)
                    .padding(.top, 20)
                    
                    Spacer()
                }
                
                // Экран старта / поражения
                if !isStarted || isGameOver {
                    VStack(spacing: 16) {
                        Text(isGameOver ? "ИГРА ОКОНЧЕНА" : "SABIK DASH")
                            .font(.system(size: 32, weight: .black, design: .monospaced))
                            .foregroundColor(isGameOver ? .pink : .cyan)
                            .shadow(color: isGameOver ? .pink : .cyan, radius: 10)
                        
                        if isGameOver {
                            Text("Очки: \(score)")
                                .font(.system(size: 20, weight: .bold, design: .monospaced))
                                .foregroundColor(.white)
                        }
                        
                        Text(isGameOver ? "Нажми, чтобы начать заново" : "Нажми на экран для прыжка")
                            .font(.system(size: 16, weight: .semibold, design: .monospaced))
                            .foregroundColor(.white.opacity(0.85))
                            .padding(.horizontal, 20)
                            .padding(.vertical, 10)
                            .background(Color.white.opacity(0.12))
                            .cornerRadius(10)
                    }
                    .padding(24)
                    .background(Color.black.opacity(0.65))
                    .cornerRadius(16)
                    .overlay(
                        RoundedRectangle(cornerRadius: 16)
                            .stroke(Color.cyan.opacity(0.5), lineWidth: 1.5)
                    )
                }
            }
            .contentShape(Rectangle())
            .onTapGesture {
                handleTap()
            }
            .onReceive(timer) { _ in
                updateGame(screenWidth: geo.size.width, playerX: playerX, groundY: groundY)
            }
        }
    }
    
    private func handleTap() {
        if !isStarted {
            isStarted = true
            jump()
            return
        }
        
        if isGameOver {
            resetGame()
            return
        }
        
        if isGrounded {
            jump()
        }
    }
    
    private func jump() {
        velocityY = jumpForce
        isGrounded = false
    }
    
    private func resetGame() {
        playerY = 0
        velocityY = 0
        rotation = 0
        isGrounded = true
        obstacles.removeAll()
        score = 0
        gameSpeed = 6.5
        spawnCooldown = 25
        isGameOver = false
        isStarted = true
    }
    
    private func updateGame(screenWidth: CGFloat, playerX: CGFloat, groundY: CGFloat) {
        guard isStarted && !isGameOver else { return }
        
        // Физика прыжка
        velocityY += gravity
        playerY += velocityY
        
        if !isGrounded {
            rotation += 6.2
        }
        
        if playerY >= 0 {
            playerY = 0
            velocityY = 0
            isGrounded = true
            // Выравниваем угол куба при приземлении кратно 90 градусам
            rotation = (rotation / 90.0).rounded() * 90.0
        }
        
        // Движение препятствий
        for i in obstacles.indices {
            obstacles[i].x -= gameSpeed
        }
        
        // Удаление ушедших за экран препятствий и начисление очков
        let beforeCount = obstacles.count
        obstacles.removeAll { $0.x + $0.width < -20 }
        let passed = beforeCount - obstacles.count
        if passed > 0 {
            score += passed
            if score > highScore {
                highScore = score
            }
            // Плавное ускорение игры
            gameSpeed = min(13.0, 6.5 + CGFloat(score) * 0.12)
        }
        
        // Генерация новых препятствий
        if spawnCooldown > 0 {
            spawnCooldown -= 1
        } else {
            spawnObstacle(screenWidth: screenWidth)
            spawnCooldown = Int.random(in: 48...85)
        }
        
        // Проверка столкновений (с небольшим отступом для честного хитбокса)
        let playerRect = CGRect(
            x: playerX + 5,
            y: groundY - playerSize + playerY + 5,
            width: playerSize - 10,
            height: playerSize - 10
        )
        
        for obs in obstacles {
            let obsRect = CGRect(
                x: obs.x + (obs.isSpike ? 7 : 2),
                y: groundY - obs.height + (obs.isSpike ? 8 : 2),
                width: obs.width - (obs.isSpike ? 14 : 4),
                height: obs.height - (obs.isSpike ? 10 : 4)
            )
            
            if playerRect.intersects(obsRect) {
                isGameOver = true
                break
            }
        }
    }
    
    private func spawnObstacle(screenWidth: CGFloat) {
        let pattern = Int.random(in: 0...3)
        switch pattern {
        case 0:
            // Одиночный шип
            obstacles.append(Obstacle(x: screenWidth + 30, width: 32, height: 34, isSpike: true))
        case 1:
            // Двойной шип
            obstacles.append(Obstacle(x: screenWidth + 30, width: 30, height: 32, isSpike: true))
            obstacles.append(Obstacle(x: screenWidth + 60, width: 30, height: 32, isSpike: true))
        case 2:
            // Высокий блок
            obstacles.append(Obstacle(x: screenWidth + 30, width: 38, height: 42, isSpike: false))
        default:
            // Блок + шип за ним
            obstacles.append(Obstacle(x: screenWidth + 30, width: 36, height: 34, isSpike: false))
            obstacles.append(Obstacle(x: screenWidth + 68, width: 30, height: 32, isSpike: true))
        }
    }
}

struct TriangleSpike: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.midX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        path.closeSubpath()
        return path
    }
}

@main
struct SabikgramApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}
