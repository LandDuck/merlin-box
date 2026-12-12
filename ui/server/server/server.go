/*
 * # merlin-box - A sing-box + smartdns routing and proxy script solution for ASUSWRT-Merlin routers.
 * # Copyright (C) 2026 LandDuck <https://github.com/LandDuck/>
 * #
 * # This program is free software: you can redistribute it and/or modify
 * # it under the terms of the GNU General Public License as published by
 * # the Free Software Foundation, either version 3 of the License, or
 * # (at your option) any later version.
 * #
 * # This program is distributed in the hope that it will be useful,
 * # but WITHOUT ANY WARRANTY; without even the implied warranty of
 * # MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
 * # GNU General Public License for more details.
 * #
 * # You should have received a copy of the GNU General Public License
 * # along with this program.  If not, see <https://www.gnu.org/licenses/>.
 */

package server

import (
	"flag"
	"fmt"
	"io"
	"net"
	"net/http"
	"os"
	"os/exec"
	"path/filepath"
	"strconv"
	"strings"

	"github.com/LandDuck/merlin-box/global"
	"github.com/LandDuck/merlin-box/handlers"
	logger "github.com/LandDuck/merlin-box/helper/log"
	"github.com/LandDuck/merlin-box/middleware"

	"github.com/go-chi/chi/v5"
)

// getLanIP 获取路由器的 LAN IPv4 地址
func getLanIP() (string, error) {
	out, err := exec.Command("nvram", "get", "lan_ipaddr").Output()
	if err != nil {
		return "", err
	}

	ip := strings.TrimSpace(string(out))
	parsed := net.ParseIP(ip)

	if parsed == nil || parsed.To4() == nil {
		return "", fmt.Errorf("invalid LAN IPv4 address: %q", ip)
	}

	return ip, nil
}

// startHTTPServer 启动 HTTP 服务器
func startHTTPServer(port int) {
	logger.Debug("Starting HTTP server on port ", port)

	router := chi.NewRouter()

	router.Use(middleware.Auth)

	staticDir := "./wwwroot"
	if os.Getenv("APP_ENV") == global.EnvDev {
		staticDir = "./../front"
	} else {
		global.CurrentEnv = global.EnvProd
	}
	logger.Debug("Using static directory: ", staticDir)

	router.Get("/", func(w http.ResponseWriter, r *http.Request) {
		http.ServeFile(w, r, filepath.Join(staticDir, "index.html"))
	})
	router.Handle("/*", http.FileServer(http.Dir(staticDir)))

	router.Post("/api/login", handlers.Login)
	router.Post("/api/init", handlers.Init)
	router.Post("/api/status", handlers.Status)
	router.Post("/api/delay", handlers.Delay)
	router.Post("/api/remote_version", handlers.RemoteVersion)
	router.Post("/api/update", handlers.Update)
	router.Post("/api/logout", handlers.Logout)
	router.Post("/api/change_password", handlers.ChangePassword)
	router.Post("/api/get_device_control_config", handlers.GetDeviceControlConfig)
	router.Post("/api/save_device_control_config", handlers.SaveDeviceControlConfig)
	router.Post("/api/get_ip4_control_config", handlers.GetIP4ControlConfig)
	router.Post("/api/save_ip4_control_config", handlers.SaveIP4ControlConfig)
	router.Post("/api/get_ip6_control_config", handlers.GetIP6ControlConfig)
	router.Post("/api/save_ip6_control_config", handlers.SaveIP6ControlConfig)
	router.Post("/api/get_domain_control_config", handlers.GetDomainControlConfig)
	router.Post("/api/save_domain_control_config", handlers.SaveDomainControlConfig)
	router.Post("/api/get_base_config", handlers.GetBaseConfig)
	router.Post("/api/save_base_config", handlers.SaveBaseConfig)
	router.Post("/api/start", handlers.Start)
	router.Post("/api/stop", handlers.Stop)
	router.Post("/api/restart", handlers.Restart)

	router.Post("/api/restart_sing_box", handlers.RestartSingBox)
	router.Post("/api/restart_smartdns", handlers.RestartSmartDNS)

	router.Post("/api/restart_ui", handlers.RestartUI)
	router.Post("/api/update_rules", handlers.UpdateRules)
	router.Get("/api/ws/log", handlers.LogWS)
	router.Post("/api/show_dhcp_client_list", handlers.ShowDhcpClientList)
	router.Post("/api/save_node", handlers.SaveNode)
	router.Post("/api/load_node_list", handlers.GetNodeList)
	router.Post("/api/delete_node", handlers.DeleteNode)
	router.Post("/api/load_node", handlers.LoadNode)
	router.Post("/api/set_default_node", handlers.SetDefaultNode)

	router.Post("/api/save_subscription", handlers.SaveSubscription)
	router.Post("/api/load_subscription_list", handlers.GetSubscriptionList)
	router.Post("/api/delete_subscription", handlers.DeleteSubscription)
	router.Post("/api/load_subscription", handlers.LoadSubscription)
	router.Post("/api/update_subscription_nodes", handlers.UpdateSubscriptionNodes)

	router.Post("/api/get_isp_dns", handlers.GetIspDNS)

	logger.Success("HTTP server is running on port ", port)

	lanIP, err := getLanIP()
	if err != nil {
		//使用默认的 0.0.0.0
		logger.Warn("Failed to get LAN IPv4 address, using 0.0.0.0")
		lanIP = "0.0.0.0"
	}

	address := net.JoinHostPort(lanIP, strconv.Itoa(port))

	if err := http.ListenAndServe(address, router); err != nil {
		logger.Error("HTTP server failed: ", err)
		os.Exit(1)
	}
}

// RunServer 运行 HTTP 服务器
func RunServer(args []string) error {
	logger.Debug("Initializing server command with args: ", args)
	flagSet := flag.NewFlagSet("server", flag.ContinueOnError)
	flagSet.SetOutput(io.Discard)

	port := flagSet.Int("port", global.DefaultPort, "HTTP server port")
	if err := flagSet.Parse(args); err != nil {
		logger.Warn("usage: ", filepath.Base(os.Args[0]), " server --port <port>")
		logger.Error("invalid server arguments: ", err)
		return fmt.Errorf("usage: %s server --port <port>", filepath.Base(os.Args[0]))
	}
	if flagSet.NArg() > 0 {
		logger.Warn("server command does not accept positional arguments: ", flagSet.Args())
		return fmt.Errorf("server command does not accept positional arguments: %v", flagSet.Args())
	}
	if *port < 1 || *port > 65535 {
		logger.Warn("invalid port: ", *port)
		return fmt.Errorf("invalid port: %d", *port)
	}

	startHTTPServer(*port)
	return nil
}
