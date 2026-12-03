
CREATE VIEW support.server_domain
AS
SELECT server_name,domain FROM support.server_domains WHERE server_name = @@servername
