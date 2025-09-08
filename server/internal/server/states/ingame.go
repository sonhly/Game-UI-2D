package states

import (
	"context"
	"fmt"
	"log"
	"math"
	"server/internal/server"
	"server/internal/server/objects"
	"server/pkg/packets"
	"time"
)

type InGame struct {
	client                 server.ClientInterfacer
	player                 *objects.Player
	logger                 *log.Logger
	cancelPlayerUpdateLoop context.CancelFunc
}

const moveSpeed = 80.0

func (g *InGame) Name() string {
	return "InGame"
}
func (g *InGame) SetClient(client server.ClientInterfacer) {
	g.client = client
	loggingPrefix := fmt.Sprintf("Client %d [%s]: ", client.Id(), g.Name())
	g.logger = log.New(log.Writer(), loggingPrefix, log.LstdFlags)
}

func (g *InGame) OnEnter() {
	g.logger.Printf("Adding player %s to the shared collection", g.player.Name)
	go g.client.SharedGameObjects().Players.Add(g.player, g.client.Id())
	g.player.X = 200.0
	g.player.Y = 240.0
	g.player.Speed = moveSpeed

	g.client.SocketSend(packets.NewPlayer(g.client.Id(), g.player))
}

func (g *InGame) HandleMessage(senderId uint64, message packets.Msg) {
	switch message := message.(type) {
	case *packets.Packet_Player:
		g.handlePlayer(senderId, message)
	case *packets.Packet_PlayerDirection:
		g.handlePlayerDirection(senderId, message)
	case *packets.Packet_PlayerStop:
		g.handlePlayerStop(senderId, message)
	}

}

func (g *InGame) handlePlayerStop(senderId uint64, _ *packets.Packet_PlayerStop) {
	if senderId != g.client.Id() {
		return
	}

	// Ngắt loop và reset
	if g.cancelPlayerUpdateLoop != nil {
		g.cancelPlayerUpdateLoop()
		g.cancelPlayerUpdateLoop = nil
	}

	// Đặt tốc độ = 0
	g.player.Speed = 0

	// Gửi update ngay lập tức cho các client khác
	updatePacket := packets.NewPlayer(g.client.Id(), g.player)
	g.client.Broadcast(updatePacket)
	go g.client.SocketSend(updatePacket)
}
func (g *InGame) handlePlayerDirection(senderId uint64, message *packets.Packet_PlayerDirection) {
	if senderId != g.client.Id() {
		return
	}

	// Cập nhật hướng và tốc độ
	g.player.Direction = message.PlayerDirection.Direction
	g.player.Speed = moveSpeed

	// Nếu loop chưa chạy thì khởi động lại
	if g.cancelPlayerUpdateLoop == nil {
		ctx, cancel := context.WithCancel(context.Background())
		g.cancelPlayerUpdateLoop = cancel
		go g.updatePlayerLoop(ctx)
	}
}

func (g *InGame) OnExit() {
	if g.cancelPlayerUpdateLoop != nil {
		g.cancelPlayerUpdateLoop()
	}
	g.client.SharedGameObjects().Players.Remove(g.client.Id())
}

func (g *InGame) handlePlayer(senderId uint64, message *packets.Packet_Player) {
	if senderId == g.client.Id() {
		g.logger.Println("Recived player message from our own client, ignoring")
		return
	}
	g.client.SocketSendAs(message, senderId)
}

func (g *InGame) updatePlayerLoop(ctx context.Context) {
	const delta float64 = 0.02
	ticker := time.NewTicker(time.Duration(delta*1000) * time.Millisecond)
	defer ticker.Stop()

	for {
		select {
		case <-ticker.C:
			g.syncPlayer(delta)
		case <-ctx.Done():
			return
		}
	}
}

func (g *InGame) syncPlayer(delta float64) {
	dir := g.player.Direction

	vx := g.player.Speed * math.Cos(dir)
	vy := g.player.Speed * math.Sin(dir)

	g.player.X += vx * delta
	g.player.Y += vy * delta

	updatePacket := packets.NewPlayer(g.client.Id(), g.player)
	g.client.Broadcast(updatePacket)
	go g.client.SocketSend(updatePacket)

}
