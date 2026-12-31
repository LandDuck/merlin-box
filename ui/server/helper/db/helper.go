/*
 * # merlin-box - A sing-box + smartdns routing and proxy script solution for ASUSWRT-Merlin routers.
 * # Copyright (C) 2027 LandDuck <https://github.com/LandDuck/>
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

package db

import (
	"crypto/md5"
	"encoding/hex"
	"encoding/json"
	"fmt"
	"os"
	"sort"
	"strconv"
	"strings"

	"github.com/LandDuck/merlin-box/global"
	logger "github.com/LandDuck/merlin-box/helper/log"
	dbModel "github.com/LandDuck/merlin-box/model/db"
	"github.com/LandDuck/merlin-box/model/resp"
)

// ReadFile 读取数据库文件并解析为 dbModel.File 结构体
func ReadFile() (dbModel.Database, error) {
	content, err := os.ReadFile(global.DbPath)
	if err != nil {
		return dbModel.Database{}, err
	}
	var file dbModel.Database
	if err = json.Unmarshal(content, &file); err != nil {
		return dbModel.Database{}, err
	}
	return file, nil
}

// CheckManager 检查管理员用户名和密码是否匹配
func CheckManager(username, password string) (bool, error) {
	file, err := ReadFile()
	if err != nil {
		return false, err
	}

	passwordMD5 := md5.Sum([]byte(password))
	passwordHash := hex.EncodeToString(passwordMD5[:])

	for _, manager := range file.Managers {
		if manager.Username == username && manager.Password == passwordHash {
			return true, nil
		}
	}
	return false, nil
}

// ChangeManagerPassword 修改指定管理员密码（明文会按 MD5 小写存储）
func ChangeManagerPassword(username, password string) error {
	file, err := ReadFile()
	if err != nil {
		return err
	}

	passwordMD5 := md5.Sum([]byte(password))
	passwordHash := hex.EncodeToString(passwordMD5[:])

	found := false
	for i := range file.Managers {
		if file.Managers[i].Username == username {
			file.Managers[i].Password = passwordHash
			found = true
			break
		}
	}
	if !found {
		return os.ErrNotExist
	}

	content, err := json.MarshalIndent(file, "", "  ")
	if err != nil {
		return err
	}
	return os.WriteFile(global.DbPath, content, 0o644)
}

// GetDeviceControlConfig 获取设备控制配置
func GetDeviceControlConfig() (dbModel.DeviceInfo, error) {
	file, err := ReadFile()
	if err != nil {
		return dbModel.DeviceInfo{}, err
	}
	return file.Device, nil
}

// SaveDeviceControlConfig 保存设备控制配置
func SaveDeviceControlConfig(deviceInfo dbModel.DeviceInfo) error {
	file, err := ReadFile()
	if err != nil {
		return err
	}
	file.Device = deviceInfo

	content, err := json.MarshalIndent(file, "", "  ")
	if err != nil {
		return err
	}

	//需要同步处理 global.ResDir 目录下的 device_blacklist.txt  和 device_whitelist.txt
	//如果 trim 后结果为空，则删除文件；如果不为空，则写入文件
	blacklistPath := global.ResDir + "/device_blacklist.txt"
	whitelistPath := global.ResDir + "/device_whitelist.txt"

	if strings.TrimSpace(deviceInfo.Blacklist) == "" {
		if err := os.Remove(blacklistPath); err != nil && !os.IsNotExist(err) {
			logger.Warn("remove blacklist file failed:", err)
		}
	} else {
		if err := os.WriteFile(blacklistPath, []byte(deviceInfo.Blacklist), 0o644); err != nil {
			logger.Warn("write blacklist file failed:", err)
		}
	}
	if strings.TrimSpace(deviceInfo.Whitelist) == "" {
		if err := os.Remove(whitelistPath); err != nil && !os.IsNotExist(err) {
			logger.Warn("remove whitelist file failed:", err)
		}
	} else {
		if err := os.WriteFile(whitelistPath, []byte(deviceInfo.Whitelist), 0o644); err != nil {
			logger.Warn("write whitelist file failed:", err)
		}
	}

	return os.WriteFile(global.DbPath, content, 0o644)
}

// syncConfigFile 同步配置文件到 res 目录
func syncConfigFile(path string, content string) error {

	if strings.TrimSpace(content) == "" {

		//判断 path 在 DoNotDeleteFiles 列表中是否存在
		exists := false
		for _, f := range global.DoNotDeleteFiles {
			if strings.HasSuffix(path, f) {
				exists = true
				break
			}
		}

		if exists {
			//如果在 DoNotDeleteFiles 列表中，不删除文件, 直接写入空内容
			return os.WriteFile(path, []byte(content), 0o644)
		}

		//删除
		if err := os.Remove(path); err != nil && !os.IsNotExist(err) {
			return err
		}

		return nil
	}
	return os.WriteFile(path, []byte(content), 0o644)
}

// GetIP4ControlConfig 获取 IPv4 控制配置
func GetIP4ControlConfig() (dbModel.IPControlInfo, error) {
	file, err := ReadFile()
	if err != nil {
		return dbModel.IPControlInfo{}, err
	}
	return file.IP4, nil
}

// SaveIP4ControlConfig 保存 IPv4 控制配置
func SaveIP4ControlConfig(ipInfo dbModel.IPControlInfo) error {
	file, err := ReadFile()
	if err != nil {
		return err
	}
	file.IP4 = ipInfo

	content, err := json.MarshalIndent(file, "", "  ")
	if err != nil {
		return err
	}

	whitelistPath := global.ResDir + "/ip4-whitelist.txt"
	blacklistPath := global.ResDir + "/ip4-blacklist.txt"
	if err := syncConfigFile(whitelistPath, ipInfo.Whitelist); err != nil {
		logger.Warn("write IPv4 whitelist file failed:", err)
	}
	if err := syncConfigFile(blacklistPath, ipInfo.Blacklist); err != nil {
		logger.Warn("write IPv4 blacklist file failed:", err)
	}
	return os.WriteFile(global.DbPath, content, 0o644)
}

// GetIP6ControlConfig 获取 IPv6 控制配置
func GetIP6ControlConfig() (dbModel.IPControlInfo, error) {
	file, err := ReadFile()
	if err != nil {
		return dbModel.IPControlInfo{}, err
	}
	return file.IP6, nil
}

// SaveIP6ControlConfig 保存 IPv6 控制配置
func SaveIP6ControlConfig(ipInfo dbModel.IPControlInfo) error {
	file, err := ReadFile()
	if err != nil {
		return err
	}
	file.IP6 = ipInfo

	content, err := json.MarshalIndent(file, "", "  ")
	if err != nil {
		return err
	}

	whitelistPath := global.ResDir + "/ip6-whitelist.txt"
	blacklistPath := global.ResDir + "/ip6-blacklist.txt"
	if err := syncConfigFile(whitelistPath, ipInfo.Whitelist); err != nil {
		logger.Warn("write IPv6 whitelist file failed:", err)
	}
	if err := syncConfigFile(blacklistPath, ipInfo.Blacklist); err != nil {
		logger.Warn("write IPv6 blacklist file failed:", err)
	}
	return os.WriteFile(global.DbPath, content, 0o644)
}

// GetDomainControlConfig 获取域名控制配置
func GetDomainControlConfig() (dbModel.DomainControlInfo, error) {
	file, err := ReadFile()
	if err != nil {
		return dbModel.DomainControlInfo{}, err
	}
	return file.Domain, nil
}

// SaveDomainControlConfig 保存域名控制配置
func SaveDomainControlConfig(domainInfo dbModel.DomainControlInfo) error {
	file, err := ReadFile()
	if err != nil {
		return err
	}
	file.Domain = domainInfo

	content, err := json.MarshalIndent(file, "", "  ")
	if err != nil {
		return err
	}

	blacklistPath := global.ResDir + "/site-blacklist.txt"
	blocklistPath := global.ResDir + "/site-blocklist.txt"
	whitelistPath := global.ResDir + "/site-whitelist.txt"
	hostsPath := global.ResDir + "/hosts.txt"
	if err := syncConfigFile(blacklistPath, domainInfo.Blacklist); err != nil {
		logger.Warn("write domain blacklist file failed:", err)
	}
	if err := syncConfigFile(blocklistPath, domainInfo.Blocklist); err != nil {
		logger.Warn("write domain blocklist file failed:", err)
	}
	if err := syncConfigFile(whitelistPath, domainInfo.Whitelist); err != nil {
		logger.Warn("write domain whitelist file failed:", err)
	}
	if err := syncConfigFile(hostsPath, domainInfo.Hostlist); err != nil {
		logger.Warn("write hosts file failed:", err)
	}
	return os.WriteFile(global.DbPath, content, 0o644)
}

// GetBaseConfig 获取基础配置（含DNS）
func GetBaseConfig() (resp.BaseConfigFull, error) {
	file, err := ReadFile()
	if err != nil {
		return resp.BaseConfigFull{}, err
	}
	return resp.BaseConfigFull{
		EnableIPv6:     file.BaseConfig.EnableIPv6,
		EnableUDP:      file.BaseConfig.EnableUDP,
		DisableQUIC:    file.BaseConfig.DisableQUIC,
		RouteSelfProxy: file.BaseConfig.RouteSelfProxy,
		DnsDirect:      file.DNS.Direct,
		DnsProxy:       file.DNS.Proxy,
		TcpFastOpen:    file.BaseConfig.TcpFastOpen,
		DisableWebRTC:  file.BaseConfig.DisableWebRTC,
		Mode:           file.BaseConfig.Mode,
		IpMode:         file.BaseConfig.IpMode,
	}, nil
}

// SaveBaseConfig 保存基础配置（含DNS）
func SaveBaseConfig(config resp.BaseConfigFull) error {
	file, err := ReadFile()
	if err != nil {
		return err
	}
	file.BaseConfig = dbModel.BaseConfigInfo{
		EnableIPv6:     config.EnableIPv6,
		EnableUDP:      config.EnableUDP,
		DisableQUIC:    config.DisableQUIC,
		RouteSelfProxy: config.RouteSelfProxy,
		TcpFastOpen:    config.TcpFastOpen,
		DisableWebRTC:  config.DisableWebRTC,
		Mode:           config.Mode,
		IpMode:         config.IpMode,
	}
	file.DNS = dbModel.DNSInfo{
		Direct: config.DnsDirect,
		Proxy:  config.DnsProxy,
	}

	content, err := json.MarshalIndent(file, "", "  ")
	if err != nil {
		return err
	}
	return os.WriteFile(global.DbPath, content, 0o644)
}

const (
	defaultEnableIPv6     = 1
	defaultDisableQUIC    = 1
	defaultEnableUDP      = 0
	defaultRouteSelfProxy = 0
	defaultTcpFastOpen    = 0
	defaultDisableWebRTC  = 0
	defaultIpMode         = "chn"
)

// GetBaseConfigScriptArgs 获取 start/restart 使用的基础配置脚本参数
func GetBaseConfigScriptArgs() ([]string, error) {
	content, err := os.ReadFile(global.DbPath)
	if err != nil {
		return nil, err
	}

	var file struct {
		BaseConfig struct {
			EnableIPv6     *int   `json:"enableIPv6"`
			EnableUDP      *int   `json:"enableUDP"`
			DisableQUIC    *int   `json:"disableQUIC"`
			RouteSelfProxy *int   `json:"routeSelfProxy"`
			TcpFastOpen    *int   `json:"tcpFastOpen"`
			DisableWebRTC  *int   `json:"disableWebRTC"`
			IpMode         string `json:"ipMode"`
		} `json:"baseConfig"`
	}
	if err := json.Unmarshal(content, &file); err != nil {
		return nil, err
	}

	enableIPv6 := fallbackBinaryConfig(file.BaseConfig.EnableIPv6, defaultEnableIPv6)
	disableQUIC := fallbackBinaryConfig(file.BaseConfig.DisableQUIC, defaultDisableQUIC)
	enableUDP := fallbackBinaryConfig(file.BaseConfig.EnableUDP, defaultEnableUDP)
	routeSelfProxy := fallbackBinaryConfig(file.BaseConfig.RouteSelfProxy, defaultRouteSelfProxy)
	tcpFastOpen := fallbackBinaryConfig(file.BaseConfig.TcpFastOpen, defaultTcpFastOpen)
	disableWebRTC := fallbackBinaryConfig(file.BaseConfig.DisableWebRTC, defaultDisableWebRTC)
	// if ipMode is empty, use defaultIpMode
	if strings.TrimSpace(file.BaseConfig.IpMode) == "" {
		file.BaseConfig.IpMode = defaultIpMode
	}
	return []string{
		strconv.Itoa(enableIPv6),
		strconv.Itoa(disableQUIC),
		strconv.Itoa(enableUDP),
		strconv.Itoa(routeSelfProxy),
		strconv.Itoa(tcpFastOpen),
		strconv.Itoa(disableWebRTC),
		file.BaseConfig.IpMode,
	}, nil
}

// NodeTagExists 检查节点 tag 是否已存在
func NodeTagExists(tag string) (bool, error) {
	file, err := ReadFile()
	if err != nil {
		return false, err
	}
	for _, raw := range file.Nodes {
		var base struct {
			Tag string `json:"tag"`
		}
		if err := json.Unmarshal(raw, &base); err == nil && base.Tag == tag {
			return true, nil
		}
	}
	return false, nil
}

// AppendNode 将节点原始 JSON 追加到节点列表并持久化
func AppendNode(raw json.RawMessage) error {
	file, err := ReadFile()
	if err != nil {
		return err
	}
	file.Nodes = append(file.Nodes, raw)
	content, err := json.MarshalIndent(file, "", "  ")
	if err != nil {
		return err
	}
	return os.WriteFile(global.DbPath, content, 0o644)
}

// UpdateNodeByTag 根据 tag 更新节点原始 JSON
func UpdateNodeByTag(tag string, raw json.RawMessage) error {
	file, err := ReadFile()
	if err != nil {
		return err
	}
	found := false
	for i, item := range file.Nodes {
		var base struct {
			Tag string `json:"tag"`
		}
		if err := json.Unmarshal(item, &base); err == nil && base.Tag == tag {
			file.Nodes[i] = raw
			found = true
			break
		}
	}
	if !found {
		return fmt.Errorf("node not found: %s", tag)
	}
	content, err := json.MarshalIndent(file, "", "  ")
	if err != nil {
		return err
	}
	return os.WriteFile(global.DbPath, content, 0o644)
}

func fallbackBinaryConfig(value *int, defaultValue int) int {
	if value == nil {
		return defaultValue
	}
	if *value != 0 && *value != 1 && *value != 3 {
		return defaultValue
	}
	return *value
}

// isDefaultNode 判断原始 JSON 节点是否为默认节点
func isDefaultNode(raw json.RawMessage) bool {
	var n struct {
		IsDefault bool `json:"is_default"`
	}
	_ = json.Unmarshal(raw, &n)
	return n.IsDefault
}

// GetNodeList 获取节点列表，默认节点排在第一位，其余保持原始顺序
func GetNodeList() ([]json.RawMessage, error) {
	file, err := ReadFile()
	if err != nil {
		return nil, err
	}
	nodes := make([]json.RawMessage, len(file.Nodes))
	copy(nodes, file.Nodes)
	sort.SliceStable(nodes, func(i, j int) bool {
		return isDefaultNode(nodes[i]) && !isDefaultNode(nodes[j])
	})
	return nodes, nil
}

// DeleteNode 删除指定 tag 的节点
func DeleteNode(tag string) error {
	file, err := ReadFile()
	if err != nil {
		return err
	}
	newNodes := make([]json.RawMessage, 0, len(file.Nodes))
	for _, raw := range file.Nodes {
		var base struct {
			Tag string `json:"tag"`
		}
		if err := json.Unmarshal(raw, &base); err != nil || base.Tag != tag {
			newNodes = append(newNodes, raw)
		}
	}
	file.Nodes = newNodes
	content, err := json.MarshalIndent(file, "", "  ")
	if err != nil {
		return err
	}
	return os.WriteFile(global.DbPath, content, 0o644)
}

// SetDefaultNode 将指定 tag 设为默认节点，其余节点 is_default 置为 false
func SetDefaultNode(tag string) error {
	file, err := ReadFile()
	if err != nil {
		return err
	}
	found := false
	newNodes := make([]json.RawMessage, 0, len(file.Nodes))
	for _, raw := range file.Nodes {
		var node map[string]interface{}
		if err := json.Unmarshal(raw, &node); err != nil {
			newNodes = append(newNodes, raw)
			continue
		}
		nodeTag, _ := node["tag"].(string)
		if nodeTag == tag {
			node["is_default"] = true
			found = true
		} else {
			node["is_default"] = false
		}
		updated, err := json.MarshalIndent(node, "", "  ")
		if err != nil {
			newNodes = append(newNodes, raw)
			continue
		}
		newNodes = append(newNodes, updated)
	}
	if !found {
		return fmt.Errorf("node not found: %s", tag)
	}
	file.Nodes = newNodes
	content, err := json.MarshalIndent(file, "", "  ")
	if err != nil {
		return err
	}
	return os.WriteFile(global.DbPath, content, 0o644)
}

// GetNodeByTag 根据 tag 获取节点原始 JSON
func GetNodeByTag(tag string) (json.RawMessage, error) {
	file, err := ReadFile()
	if err != nil {
		return nil, err
	}
	for _, raw := range file.Nodes {
		var base struct {
			Tag string `json:"tag"`
		}
		if err := json.Unmarshal(raw, &base); err == nil && base.Tag == tag {
			return raw, nil
		}
	}
	return nil, fmt.Errorf("node not found: %s", tag)
}

// GetDefaultNode 获取默认节点原始 JSON
func GetDefaultNode() (json.RawMessage, error) {
	file, err := ReadFile()
	if err != nil {
		return nil, err
	}
	for _, raw := range file.Nodes {
		if isDefaultNode(raw) {
			return raw, nil
		}
	}
	return nil, fmt.Errorf("default node not found")
}

// writeFile 持久化数据库
func writeFile(file dbModel.Database) error {
	content, err := json.MarshalIndent(file, "", "  ")
	if err != nil {
		return err
	}
	return os.WriteFile(global.DbPath, content, 0o644)
}

// SaveSubscription 保存订阅：guid 已存在则更新，否则追加
func SaveSubscription(sub dbModel.Subscription) error {
	file, err := ReadFile()
	if err != nil {
		return err
	}
	found := false
	for i := range file.Subscriptions {
		if file.Subscriptions[i].Guid == sub.Guid {
			file.Subscriptions[i] = sub
			found = true
			break
		}
	}
	if !found {
		file.Subscriptions = append(file.Subscriptions, sub)
	}
	return writeFile(file)
}

// GetSubscriptionList 获取订阅列表
func GetSubscriptionList() ([]dbModel.Subscription, error) {
	file, err := ReadFile()
	if err != nil {
		return nil, err
	}
	if file.Subscriptions == nil {
		return []dbModel.Subscription{}, nil
	}
	return file.Subscriptions, nil
}

// DeleteSubscription 删除指定 guid 的订阅
func DeleteSubscription(guid string) error {
	file, err := ReadFile()
	if err != nil {
		return err
	}
	subs := make([]dbModel.Subscription, 0, len(file.Subscriptions))
	for _, s := range file.Subscriptions {
		if s.Guid != guid {
			subs = append(subs, s)
		}
	}
	file.Subscriptions = subs
	return writeFile(file)
}

// GetSubscriptionByGuid 根据 guid 获取订阅
func GetSubscriptionByGuid(guid string) (dbModel.Subscription, error) {
	file, err := ReadFile()
	if err != nil {
		return dbModel.Subscription{}, err
	}
	for _, s := range file.Subscriptions {
		if s.Guid == guid {
			return s, nil
		}
	}
	return dbModel.Subscription{}, fmt.Errorf("subscription not found: %s", guid)
}

// DeleteNodesByCategory 删除指定分类的所有节点
func DeleteNodesByCategory(category string) {
	file, err := ReadFile()
	if err != nil {
		return
	}
	nodes := make([]json.RawMessage, 0, len(file.Nodes))
	for _, n := range file.Nodes {
		var base struct {
			Category string `json:"category"`
		}
		if err := json.Unmarshal(n, &base); err == nil && base.Category != category {
			nodes = append(nodes, n)
		}
	}
	file.Nodes = nodes
	_ = writeFile(file)
}

// SetDefaultNodeByIndex 根据索引设置默认节点，索引从 0 开始
func SetDefaultNodeByIndex(index int) {
	file, err := ReadFile()
	if err != nil {
		return
	}
	if index < 0 || index >= len(file.Nodes) {
		return
	}
	for i := range file.Nodes {
		var node map[string]any
		if err := json.Unmarshal(file.Nodes[i], &node); err != nil {
			continue
		}
		node["is_default"] = i == index
		updated, err := json.MarshalIndent(node, "", "  ")
		if err != nil {
			continue
		}
		file.Nodes[i] = updated
	}
	_ = writeFile(file)
}
