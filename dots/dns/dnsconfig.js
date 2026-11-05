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

  TXT("@", "v=spf1 include:_spf.mx.cloudflare.net ~all"),
);

D(
  "kachex.com",
  REG_NONE,
  DnsProvider(DSP_CLOUDFLARE),

  DefaultTTL(1),

  // DEFAULT
  ALIAS("@", "node.kachex.com."),

  // ips
  A("node", "80.75.218.8"),
  A("mail", "80.75.218.8"),

  // services
  CNAME("mcp", "node.kachex.com."),

  // mailserver
  CNAME("smtp", "mail.kachex.com."),

  TXT("default._domainkey", "v=DKIM1; k=rsa; p=MIIBIjANBgkqhkiG9w0BAQEFAAOCAQ8AMIIBCgKCAQEAnUvz59mk0tR/tc7EeRi/2SteNi6O+SHhnfS1Apa8tc3HLaVUalNnKx+d4mEXGM9fEMfqkU3f3c1FJtzPEJVeDI7JJZXGKl2vRqjUw3MxQ++DGsZ1crSD3CrZxbejFBtgKbQkhUce7R5WeIa4ZLrRKrW1VPy8gSwCVqdYqe6AoYVKrtBxVwG9RYbfyNd9G4SgeAjZaABZyPYVXcJuY0hzsxYQSAUsnI+kqylbwNTqFGJVeP6Ey97Fq6Dq1xp1BH2xQ5vAMT9o+SH7qkrkI7U9YHT+alhdzkgGZhDqY/yBPSI6110qcYYh2cJgzsOwzzMvyVaEXzLaUWhX0OTr6q/jaQIDAQAB"),

  TXT("@", "v=spf1 ip4:80.75.218.8 include:_spf.mx.cloudflare.net ~all"),
);
