// @ts-check
/// <reference path="types-dnscontrol.d.ts" />

var REG_NONE = NewRegistrar("none");
var DSP_CLOUDFLARE = NewDnsProvider("cloudflare");

D(
  "micartey.dev",
  REG_NONE,
  DnsProvider(DSP_CLOUDFLARE),

  DefaultTTL(1),

  // DEFAULT
  ALIAS("@", "node.sirius.micartey.dev."),

  // kvms
  A("node.sirius", "80.75.218.8"),
  A("vpn.sirius", "100.105.80.77"),
  A("homepod", "100.72.132.37"),

  // kvm server
  CNAME("artifacts", "node.sirius.micartey.dev."),
  CNAME("cdn", "node.sirius.micartey.dev."),
  CNAME("mango", "node.sirius.micartey.dev."),
  CNAME("n8n", "node.sirius.micartey.dev."),
  CNAME("proxy", "node.sirius.micartey.dev."),
  CNAME("vault", "node.sirius.micartey.dev."),
  CNAME("status", "node.sirius.micartey.dev."),
  CNAME("waka", "node.sirius.micartey.dev."),
  CNAME("code", "node.sirius.micartey.dev."),
  CNAME("auth", "node.sirius.micartey.dev."),

  CNAME("chat", "node.sirius.micartey.dev."),

  // homepod server
  CNAME("status.homepod", "homepod.micartey.dev."),
  CNAME("n8n.homepod", "homepod.micartey.dev."),
  CNAME("pihole.homepod", "homepod.micartey.dev."),
  CNAME("tradebrain.homepod", "homepod.micartey.dev."),

  // message services
  // CNAME("mattermost", "node.sirius.micartey.dev."),
  CNAME("matrix", "node.sirius.micartey.dev."),

  // minecraft server
  CNAME("cardinal", "node.sirius.micartey.dev."),

  // git
  CNAME("gitlab", "node.sirius.micartey.dev."),
  CNAME("registry", "node.sirius.micartey.dev."),
  CNAME("pages", "node.sirius.micartey.dev."),

  TXT("default._domainkey", "v=DKIM1; k=rsa; p=MIIBIjANBgkqhkiG9w0BAQEFAAOCAQ8AMIIBCgKCAQEArikx8aLDnhvcwVGE4ymVoMrP8RwL9/PFqWJ0NvFtzxJxf10xZh9z5yETngFph1kP2LiNrl+p5Fx5cIptLabaO4NK6JwCt/cCwGBXVmaqTz7VIeqb2nu8NRFIfdew9I8vBesYwxjtZXKgdkHY54DrCOkwi7XYDkjYHJosECX2HLnPjXmJYGr0RTukHZo3T0fitaqMoh8vMbbljTq/wUE4x0Cj/w2t/Job+x/oc/kHR5KHTdaiOWw50xMBA5uhTYKvE46CoW4aQ8ZdJP2guIjinL314g4MxnuXmmcngesaU35lB8tDxl3QzAT7VDg9E0on2o6FjDUdj9sllkmAXfOGuwIDAQAB#"),
  TXT("_dmarc", "v=DMARC1; p=none"),

  TXT("_kachex-challenge", "kachex-domain-verification=0abc526f0bdf10f63c21a40812d31899"),

  TXT("@", "v=spf1 ip4:80.75.218.8 include:_spf.mx.cloudflare.net ~all"),
);

D(
  "kachex.com",
  REG_NONE,
  DnsProvider(DSP_CLOUDFLARE),

  DefaultTTL(1),

  // DEFAULT
  ALIAS("@", "node.kachex.com."),

  // ips
  A("node", "89.144.42.78"),
  A("vpn", "100.95.46.42"),

  // services
  CNAME("mcp", "node.kachex.com."),
  CNAME("payment", "node.kachex.com."),
  CNAME("api", "node.kachex.com."),

  // managment services
  CNAME("grafana", "vpn.kachex.com."),
  CNAME("litellm", "vpn.kachex.com."),

  // mailserver
  CNAME("mail", "vpn.kachex.com."),

  A("smtp", "89.144.42.78"),
  MX("@", 10, "smtp.kachex.com."),

  TXT("default._domainkey", "v=DKIM1; k=rsa; p=MIIBIjANBgkqhkiG9w0BAQEFAAOCAQ8AMIIBCgKCAQEA273iQ38pyQalE0jkwoYJPwR4HTAKztNrvdyzp9hfOb5um0l8Ii5JCN8C1Mg99dAZ98qpzZsR4rtuAhQChFs9YUxWcTQ/YNXLdP468e6SQkDEdiPwvjnz4kNSR03IbdQ5ho6nNv09gKBzFVD6cxUFML22FLTclJkKba/gN589oE1U4zffVHaxdm9I5g+UFnoyTAT9P/eCZJIJgj6o18STFqEQ1td1FncomwkSPzzxplpQfCMJsyJLahqWfKsB5mbp04Q1UGAtZB9N11iRa+/Ia2x7laBSbRGN90ta3+jXSYxZgiCqwWa7IRVhcIOuIiYiRdym1YIbEWgJSqDiTyxOewIDAQAB"),
  TXT("_dmarc", "v=DMARC1; p=none; rua=mailto:60793530232b4d6c83ce21d209e6652a@dmarc-reports.cloudflare.net"),

  TXT("@", "v=spf1 ip4:89.144.42.78 ~all"),
);
