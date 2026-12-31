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

package global

// DoNotDeleteFiles 不允许删除的配置文件列表
var DoNotDeleteFiles = []string{
	"site-blocklist.txt",
	"site-blacklist.txt",
	"site-whitelist.txt",
	"hosts.txt",
}

// EnvDev 开发环境
// EnvProd 生产环境
const (
	EnvDev      string = "development"
	EnvProd     string = "production"
	DefaultPort int    = 8080
)

// CurrentEnv 当前环境变量，默认为开发环境
var CurrentEnv = EnvDev

// WorkingDir 当前工作目录
var WorkingDir string

// Version 程序版本号，可在构建时通过 -ldflags 覆盖
var Version = "0.0.1"
