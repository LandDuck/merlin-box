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

import React from "react";

/**
 * AnytlsForm
 * https://sing-box.sagernet.org/configuration/outbound/anytls/
 * {
 *   "type": "anytls",
 *   "tag": "anytls-out", //这个东西添加的时候自动生成一个uuid
 *
 *   "server": "127.0.0.1",                     // IPv4 / IPv6 / domain
 *   "server_name" : "example.com",        //普通 input  必须输入 域名.   这个不是标准属性, 最终会填入 tls.server_name
 *   "server_port": 1080,                       //普通 input 只能输入数字  1->65535
 *   "password": "8JCsPssfgS8tiRwiMlhARg==", //普通 input  必须输入
 *   "idle_session_check_interval": "30s",   //不实现
 *   "idle_session_timeout": "30s", //不实现
 *   "min_idle_session": 5, //不实现
 *   "client_metadata": "", //不实现
 *   "tls": {}, //由 server_name 决定这里的 server_name; insecure开关决定这里的insecure.  支持字段示例: "tls": { "enabled": true, "server_name": "xxx.xxx.net", "insecure": false }
 *
 *   ... // 拨号字段
 * }
 */
class AnytlsForm extends React.Component {

    // 唯一的ID
    #uuid = ""

    //isDefault
    #isDefault = false;

    /**
     * 构造函数
     * @param props
     */
    constructor(props) {
        super(props);
        if (props.onRef) {
            try {
                props.onRef(this);
            } catch (e) {
                console.error("AnytlsForm onRef error", e);
            }
        }
        this.#uuid = this.$helper.getUUid();
        this.state = {
            category: "UI",
            name: "", // 节点名称
            server: "", // IPv4 / IPv6 / domain
            serverName: "", // TLS Server Name
            serverPort: "", // 端口
            password: "", // 密码
            insecure: false,
            nameError: false,
            serverError: false,
            serverNameError: false,
            serverPortError: false,
            passwordError: false,
        }
        const editData = (props.config && props.config.data) || null;
        if (editData) {
            this.#uuid = editData.tag || this.#uuid;
            this.#isDefault = editData.is_default || false;
            console.log("AnytlsForm editData", editData);
            this.state.category = editData.category || "UI";
            this.state.name = editData.name || "";
            this.state.server = editData.server || "";
            this.state.serverName = (editData.tls && editData.tls.server_name) || "";
            this.state.insecure = !!(editData.tls && editData.tls.insecure);
            this.state.serverPort = editData.server_port.toString() || "";
            this.state.password = editData.password || "";
        }
    }

    /**
     * 验证表单
     * @returns {boolean} 验证结果
     */
    validate = () => this.#validate();

    /**
     * 获取表单值
     * @returns {object} 表单值
     */
    getValue = () => {
        if (!this.#validate()) {
            return null;
        }
        return this.#buildValue(this.state);
    };

    /**
     * 构建表单值
     * @param state
     * @returns
     */
    #buildValue(state) {
        return {
            category: state.category,
            tag: this.#uuid,
            is_default: this.#isDefault,
            type: "anytls",
            name: state.name.trim(),
            server: state.server.trim(),
            server_port: Number(state.serverPort),
            password: state.password,
            tls: {
                enabled: true,
                server_name: state.serverName.trim(),
                insecure: state.insecure,
            }
        };
    }

    #validate() {
        const {name, server, serverName, serverPort, password} = this.state;
        const nameError = !name || !name.trim();
        const serverError = !server || !server.isHost();
        const serverNameError = !serverName || !serverName.trim().isDomain();
        const serverPortError = !serverPort || !serverPort.isPort();
        const passwordError = !password || !password.trim();

        this.setState({
            nameError,
            serverError,
            serverNameError,
            serverPortError,
            passwordError,
        });
        return !nameError && !serverError && !serverNameError && !serverPortError && !passwordError;
    }

    /**
     * 渲染方法
     * @return
     */
    render() {
        return <div className="add-node-form">
            <div className="form-item">
                <label>节点名称</label>
                <div className="form-field">
                    <div className={`nlc-input ${this.state.nameError ? "error" : ""}`}>
                        <input type="text" placeholder="节点名称" value={this.state.name} onChange={(e) => {
                            this.state.name = e.target.value;
                            this.setState({
                                name: this.state.name
                            });
                            this.#validate();
                        }}/>
                    </div>
                </div>
            </div>
            <div className="form-item">
                <label>服务器</label>
                <div className="form-field">
                    <div className={`nlc-input ${this.state.serverError ? "error" : ""}`}>
                        <input type="text" placeholder="IPv4 / IPv6 / 域名" value={this.state.server} onChange={(e) => {
                            this.state.server = e.target.value;
                            this.setState({
                                server: this.state.server
                            });
                            this.#validate();
                        }}/>
                    </div>
                </div>
            </div>
            <div className="form-item">
                <label>Server Name</label>
                <div className="form-field">
                    <div className={`nlc-input ${this.state.serverNameError ? "error" : ""}`}>
                        <input type="text" placeholder="TLS域名，如 example.com" value={this.state.serverName} onChange={(e) => {
                            this.state.serverName = e.target.value;
                            this.setState({
                                serverName: this.state.serverName
                            });
                            this.#validate();
                        }}/>
                    </div>
                </div>
            </div>
            <div className="form-item">
                <label>端口</label>
                <div className="form-field">
                    <div className={`nlc-input ${this.state.serverPortError ? "error" : ""}`}>
                        <input type="number" min="1" max="65535" placeholder="1 - 65535" value={this.state.serverPort}
                               onChange={(e) => {
                                   this.state.serverPort = e.target.value;
                                   this.setState({
                                       serverPort: this.state.serverPort
                                   });
                                   this.#validate();
                               }}/>
                    </div>
                </div>
            </div>
            <div className="form-item">
                <label>密码</label>
                <div className="form-field">
                    <div className={`nlc-input ${this.state.passwordError ? "error" : ""}`}>
                        <input type="password" placeholder="请输入密码" value={this.state.password} onChange={(e) => {
                            this.state.password = e.target.value;
                            this.setState({
                                password: this.state.password
                            });
                            this.#validate();
                        }}/>
                    </div>
                </div>
            </div>
            <div className="form-item">
                <label>Insecure</label>
                <div className="form-field">
                    <div className="nlc-empty">
                        <antd.Tooltip title=" 开启后将跳过 TLS 证书验证，不安全！！！">
                            <antd.Switch
                                checked={this.state.insecure}
                                onChange={(val) => {
                                    this.setState({insecure: val});
                                }}
                            />
                        </antd.Tooltip>
                    </div>

                </div>
            </div>
        </div>
    }
}

export default AnytlsForm
