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

/**
 * BaseConfig
 */
class BaseConfig extends React.Component {
    //域名Mode
    #modeOptions = [
        {
            "value": "chn",
            "label": "中国大陆白名单"
        },
        {
            "value": "gfw",
            "label": "GFW黑名单"
        },
        {
            "value": "ai",
            "label": "AI模式"
        }
    ]
    //IP Mode
    #ipModeOptions = [
        {
            "value": "0",
            "label": "关闭"
        },
        {
            "value": "chn",
            "label": "中国大陆"
        }
    ]
    //直连DNS列表
    #directDnsList = [
        {
            label: "Public UDP IPv4",
            options: [
                {
                    "value": "223.5.5.5",
                    "label": "阿里 DNS(223.5.5.5)"
                },
                {
                    "value": "223.6.6.6",
                    "label": "阿里 DNS(223.6.6.6)"
                },
                {
                    "value": "119.28.28.28",
                    "label": "腾讯 DNSPod(119.28.28.28)"
                },
                {
                    "value": "119.29.29.29",
                    "label": "腾讯 DNSPod(119.29.29.29)"
                },
                {
                    "value": "114.114.114.114",
                    "label": "114 DNS(114.114.114.114)"
                },
                {
                    "value": "114.114.115.115",
                    "label": "114 DNS(114.114.115.115)"
                },
                {
                    "value": "180.76.76.76",
                    "label": "百度 DNS(180.76.76.76)"
                },
                {
                    "value": "180.184.1.1",
                    "label": "火山引擎 DNS(180.184.1.1)"
                },
                {
                    "value": "180.184.2.2",
                    "label": "火山引擎 DNS(180.184.2.2)"
                },
                {
                    "value": "1.2.4.8",
                    "label": "CNNIC SDNS(1.2.4.8)"
                },
                {
                    "value": "210.2.4.8",
                    "label": "CNNIC SDNS(210.2.4.8)"
                },
                {
                    "value": "8.8.8.8",
                    "label": "Google DNS(8.8.8.8)"
                },
                {
                    "value": "8.8.4.4",
                    "label": "Google DNS(8.8.4.4)"
                },
                {
                    "value": "1.1.1.1",
                    "label": "Cloudflare DNS(1.1.1.1)"
                },
                {
                    "value": "1.0.0.1",
                    "label": "Cloudflare DNS(1.0.0.1)"
                }
            ]
        },
        {
            label: "Public UDP IPv6",
            options: [
                {
                    "value": "2400:3200::1",
                    "label": "阿里 DNS(2400:3200::1)"
                },
                {
                    "value": "2400:3200:baba::1",
                    "label": "阿里 DNS(2400:3200:baba::1)"
                },
                {
                    "value": "2402:4e00::",
                    "label": "腾讯 DNSPod(2402:4e00::)"
                },
                {
                    "value": "2402:4e00:1::",
                    "label": "腾讯 DNSPod(2402:4e00:1::)"
                },
                {
                    "value": "2001:dc7:1000::1",
                    "label": "CNNIC SDNS(2001:dc7:1000::1)"
                },
                {
                    "value": "2001:4860:4860::8888",
                    "label": "Google DNS(2001:4860:4860::8888)"
                },
                {
                    "value": "2001:4860:4860::8844",
                    "label": "Google DNS(2001:4860:4860::8844)"
                },
                {
                    "value": "2606:4700:4700::1111",
                    "label": "Cloudflare DNS(2606:4700:4700::1111)"
                },
                {
                    "value": "2606:4700:4700::1001",
                    "label": "Cloudflare DNS(2606:4700:4700::1001)"
                }
            ]
        },
    ]
    //代理DNS列表
    #proxyDnsList = [
        {
            label: "DoH IPv4",
            options: [
                {
                    "value": "https://1.1.1.1/dns-query",
                    "label": "Cloudflare"
                },
                {
                    "value": "https://1.1.1.2/dns-query",
                    "label": "Cloudflare Security"
                },
                {
                    "value": "https://1.1.1.3/dns-query",
                    "label": "Cloudflare Family"
                },
                {
                    "value": "https://8.8.8.8/dns-query",
                    "label": "Google"
                },
                {
                    "value": "https://9.9.9.9/dns-query",
                    "label": "Quad9 Security"
                },
                {
                    "value": "https://9.9.9.10/dns-query",
                    "label": "Quad9 Unfiltered"
                },
                {
                    "value": "https://9.9.9.11/dns-query",
                    "label": "Quad9 Security + ECS"
                },
                {
                    "value": "https://94.140.14.14/dns-query",
                    "label": "AdGuard"
                },
                {
                    "value": "https://94.140.14.15/dns-query",
                    "label": "AdGuard Family"
                },
                {
                    "value": "https://208.67.222.222/dns-query",
                    "label": "OpenDNS"
                }
            ]
        },
        {
            label: "DoH IPv6",
            options: [
                {
                    "value": "https://[2606:4700:4700::1111]/dns-query",
                    "label": "Cloudflare"
                },
                {
                    "value": "https://[2606:4700:4700::1112]/dns-query",
                    "label": "Cloudflare Security"
                },
                {
                    "value": "https://[2606:4700:4700::1113]/dns-query",
                    "label": "Cloudflare Family"
                },
                {
                    "value": "https://[2001:4860:4860::8888]/dns-query",
                    "label": "Google"
                },
                {
                    "value": "https://[2620:fe::fe]/dns-query",
                    "label": "Quad9 Security"
                },
                {
                    "value": "https://[2620:fe::10]/dns-query",
                    "label": "Quad9 Unfiltered"
                },
                {
                    "value": "https://[2620:fe::11]/dns-query",
                    "label": "Quad9 Security + ECS"
                },
                {
                    "value": "https://[2a10:50c0::ad1:ff]/dns-query",
                    "label": "AdGuard"
                },
                {
                    "value": "https://[2a10:50c0::bad1:ff]/dns-query",
                    "label": "AdGuard Family"
                },
                {
                    "value": "https://[2620:119:35::35]/dns-query",
                    "label": "OpenDNS"
                }
            ]
        },
    ]
    //TcpFastOpen选项列表
    #tcpFastOpenOptions = [
        {
            "value": 0,
            "label": "关闭(0)"
        },
        {
            "value": 1,
            "label": "客户端(1)"
        },
        {
            "value": 3,
            "label": "客户及服务端(3)"
        }
    ]

    /**
     * 构造方法
     * @param props
     */
    constructor(props) {
        super(props);
        this.state = {
            inited: false,

            directDnsList: this.#directDnsList,

            enableIPv6: 1,
            enableUDP: 0,
            disableQUIC: 1,
            routeSelfProxy: 0,
            tcpFastOpen: 0, //0:关闭，1:仅客户端 3:客户端+服务端

            dnsDirect1: "223.5.5.5",
            dnsDirect2: "119.28.28.28",

            dnsProxy1: "https://1.1.1.1/dns-query",
            dnsProxy2: "https://8.8.8.8/dns-query",

            mode: "chn",
            ipMode: "chn"
        };
    }

    /**
     * 组件挂载完成后执行
     */
    componentDidMount() {
        this.#load();
    }

    /**
     * 加载数据
     */
    #load() {
        //获取ISP DNS列表
        this.$http.sendPost({
            url: this.$config.apis.comm_getIspDNS,
            success: (data) => {
                if (data && data.length > 0) {
                    const arr = data.split(" ");
                    const ispDns = {
                        label: "ISP DNS",
                        options: []
                    }
                    for (let i = 0; i < arr.length; i++) {
                        const ip = arr[i].trim();
                        ispDns.options.push({
                            value: ip,
                            label: `ISP DNS ${i + 1} (${ip})`
                        })
                    }
                    if (ispDns.options.length > 0) {
                        this.setState({
                            directDnsList: [ispDns, ...this.#directDnsList]
                        });
                    }
                }
            },
            fail: (err) => {
                return true;
            }
        });
        // 获取基础配置
        this.$http.sendPost({
            url: this.$config.apis.comm_getBaseConfig,
            success: (data) => {
                this.setState({
                    enableIPv6: data.enableIPv6 ?? 1,
                    enableUDP: data.enableUDP ?? 0,
                    disableQUIC: data.disableQUIC ?? 1,
                    routeSelfProxy: data.routeSelfProxy ?? 0,
                    tcpFastOpen: data.tcpFastOpen ?? 0,
                    disableWebRTC: data.disableWebRTC ?? 0,
                    dnsDirect1: (data.dnsDirect && data.dnsDirect[0]) || "223.5.5.5",
                    dnsDirect2: (data.dnsDirect && data.dnsDirect[1]) || "119.28.28.28",
                    dnsProxy1: (data.dnsProxy && data.dnsProxy[0]) || "https://1.1.1.1/dns-query",
                    dnsProxy2: (data.dnsProxy && data.dnsProxy[1]) || "https://8.8.8.8/dns-query",
                    mode: data.mode || "chn",
                    ipMode: data.ipMode || "chn",
                    inited: true
                });
            }
        });
    }

    /**
     * 保存数据（合并传入的更新值，避免 setState 异步问题）
     * @param {object} updates - 需要更新的字段
     */
    #saveWith(updates) {
        const s = {...this.state, ...updates};

        if (s.dnsDirect1 === s.dnsDirect2) {
            this.$helper.error("直连DNS不能配置相同的地址");
            return;
        }
        if (s.dnsProxy1 === s.dnsProxy2) {
            this.$helper.error("代理DNS不能配置相同的地址");
            return;
        }

        this.$http.sendPost({
            url: this.$config.apis.comm_saveBaseConfig,
            data: {
                enableIPv6: s.enableIPv6,
                enableUDP: s.enableUDP,
                disableQUIC: s.disableQUIC,
                routeSelfProxy: s.routeSelfProxy,
                tcpFastOpen: s.tcpFastOpen,
                disableWebRTC: s.disableWebRTC,
                dnsDirect: [s.dnsDirect1, s.dnsDirect2],
                dnsProxy: [s.dnsProxy1, s.dnsProxy2],
                mode: s.mode,
                ipMode: s.ipMode
            },
            success: () => {
                this.$helper.success("保存成功，重启服务生效。");
            }
        });
    }

    /**
     * 渲染方法
     * @return
     */
    render() {
        return this.state.inited ? <div className="domain-config base-config mb-item">
            <div className="domain-panel">
                <div className="panel-title">
                    <span className="title-icon base-config-icon"/>
                    <h3>基础选项</h3>
                </div>
                <div className="domain-editor">
                    <div className="item">
                        <div className="item-name">
                            启用IPV6
                        </div>
                        <div className="item-comp">
                            <antd.Tooltip title="启用后，将代理IPv6流量。请确保您的本地网络及节点网络环境支持IPv6，否则可能导致网络连接问题。">
                                <antd.Switch
                                    checked={this.state.enableIPv6 === 1}
                                    onChange={(checked) => {
                                        const val = checked ? 1 : 0;
                                        this.setState({enableIPv6: val});
                                        this.#saveWith({enableIPv6: val});
                                    }}
                                />
                            </antd.Tooltip>
                        </div>
                    </div>
                    <div className="item">
                        <div className="item-name">
                            启用UDP
                        </div>
                        <div className="item-comp">
                            <antd.Tooltip title="启用后，将代理UDP流量。请确保您的节点协议支持代理UDP，否则可能导致网络连接问题。">
                                <antd.Switch
                                    checked={this.state.enableUDP === 1}
                                    onChange={(checked) => {
                                        const val = checked ? 1 : 0;
                                        this.setState({enableUDP: val});
                                        this.#saveWith({enableUDP: val});
                                    }}
                                />
                            </antd.Tooltip>
                        </div>
                    </div>
                    <div className="item">
                        <div className="item-name">
                            禁用QUIC
                        </div>
                        <div className="item-comp">
                            <antd.Tooltip title="QUIC协议（也就是俗称的HTTP3），走的是UDP协议，如果未启用UDP代理，流量会走直连，从而导致支持QUIC协议的网站访问异常，尤其是一些AI网站。启用后，将屏蔽QUIC协议，浏览器会退回TCP（HTTP2/1.1）。">
                                <antd.Switch
                                    checked={this.state.disableQUIC === 1}
                                    onChange={(checked) => {
                                        const val = checked ? 1 : 0;
                                        this.setState({disableQUIC: val});
                                        this.#saveWith({disableQUIC: val});
                                    }}
                                />
                            </antd.Tooltip>
                        </div>
                    </div>
                    <div className="item">
                        <div className="item-name">
                            禁用WebRTC
                        </div>
                        <div className="item-comp">
                            <antd.Tooltip title="启用后，将通过屏蔽常用端口有限拦截局域网设备的WebRTC流量，以降低真实IP泄露风险，但无法保证完全防止泄露，并可能影响视频通话等正常的WebRTC应用。">
                                <antd.Switch
                                    checked={this.state.disableWebRTC === 1}
                                    onChange={(checked) => {
                                        const val = checked ? 1 : 0;
                                        this.setState({disableWebRTC: val});
                                        this.#saveWith({disableWebRTC: val});
                                    }}
                                />
                            </antd.Tooltip>
                        </div>
                    </div>
                    <div className="item">
                        <div className="item-name">
                            路由自身代理
                        </div>
                        <div className="item-comp">
                            <antd.Tooltip title="启用后，路由自身的流量会走分流代理逻辑。但注意，仅支持代理TCP流量。">
                                <antd.Switch
                                    checked={this.state.routeSelfProxy === 1}
                                    onChange={(checked) => {
                                        const val = checked ? 1 : 0;
                                        this.setState({routeSelfProxy: val});
                                        this.#saveWith({routeSelfProxy: val});
                                    }}
                                />
                            </antd.Tooltip>
                        </div>
                    </div>
                    <div className="item">
                        <div className="item-name">
                            Tcp Fast Open
                        </div>
                        <div className="item-comp">
                            <antd.Select
                                value={this.state.tcpFastOpen}
                                style={{width: "100%"}}
                                onChange={(val) => {
                                    this.setState({tcpFastOpen: val});
                                    this.#saveWith({tcpFastOpen: val});
                                }}
                                options={this.#tcpFastOpenOptions}
                            />
                        </div>
                    </div>
                </div>
            </div>
            <div className="domain-panel">
                <div className="panel-title">
                    <span className="title-icon dns-config-icon"/>
                    <h3>DNS/IP分流</h3>
                </div>
                <div className="domain-editor">
                    <div className="item">
                        <div className="item-name">
                            直连DNS1
                        </div>
                        <div className="item-comp">
                            <antd.Select
                                value={this.state.dnsDirect1}
                                style={{width: "100%"}}
                                onChange={(val) => {
                                    this.setState({dnsDirect1: val});
                                    this.#saveWith({dnsDirect1: val});
                                }}
                                options={this.state.directDnsList}
                            />
                        </div>
                    </div>
                    <div className="item">
                        <div className="item-name">
                            直连DNS2
                        </div>
                        <div className="item-comp">
                            <antd.Select
                                value={this.state.dnsDirect2}
                                style={{width: "100%"}}
                                onChange={(val) => {
                                    this.setState({dnsDirect2: val});
                                    this.#saveWith({dnsDirect2: val});
                                }}
                                options={this.state.directDnsList}
                            />
                        </div>
                    </div>
                    <div className="item">
                        <div className="item-name">
                            代理DNS1
                        </div>
                        <div className="item-comp">
                            <antd.Select
                                value={this.state.dnsProxy1}
                                style={{width: "100%"}}
                                onChange={(val) => {
                                    this.setState({dnsProxy1: val});
                                    this.#saveWith({dnsProxy1: val});
                                }}
                                options={this.#proxyDnsList}
                            />
                        </div>
                    </div>
                    <div className="item">
                        <div className="item-name">
                            代理DNS2
                        </div>
                        <div className="item-comp">
                            <antd.Select
                                value={this.state.dnsProxy2}
                                style={{width: "100%"}}
                                onChange={(val) => {
                                    this.setState({dnsProxy2: val});
                                    this.#saveWith({dnsProxy2: val});
                                }}
                                options={this.#proxyDnsList}
                            />
                        </div>
                    </div>
                </div>
                <div className="domain-editor">
                    <div className="item">
                        <div className="item-name">
                            域名分流模式
                        </div>
                        <div className="item-comp">
                            <antd.Tooltip title={
                                               <div style={{fontSize: "12px"}}>
                                                  中国大陆白名单：仅代理非大陆域名流量。<br/>
                                                  GFW黑名单：仅代理被GFW墙的域名流量。<br/>
                                                  AI模式：仅代理anthropic、openai，适用于香港用户。<br/>
                                              </div>
                                          }>
                                <antd.Select
                                    value={this.state.mode}
                                    style={{width: "100%"}}
                                    onChange={(val) => {
                                        this.setState({mode: val});
                                        this.#saveWith({mode: val});
                                    }}
                                    options={this.#modeOptions}
                                />
                            </antd.Tooltip>
                        </div>
                    </div>
                    <div className="item">
                        <div className="item-name">
                            IP分流模式
                        </div>
                        <div className="item-comp">
                            <antd.Tooltip title={
                                               <div style={{fontSize: "12px"}}>
                                                  关闭：所有流量直连。<br/>
                                                  中国大陆：中国大陆IP直连。
                                                  <hr/>
                                                  注意：配置不影响域名分流，如果域名策略走代理，相关的IP流量仍会走代理。<br/>
                                              </div>
                                          }>
                                <antd.Select
                                    value={this.state.ipMode}
                                    style={{width: "100%"}}
                                    onChange={(val) => {
                                        this.setState({ipMode: val});
                                        this.#saveWith({ipMode: val});
                                    }}
                                    options={this.#ipModeOptions}
                                />
                            </antd.Tooltip>
                        </div>
                    </div>
                </div>
            </div>
        </div> : null
    }
}

export default BaseConfig
