



CREATE VIEW dbo.ZKT7_Claim_Authorization_Log
AS
SELECT     T7FANO AS [Claim Master Code], T7FBCD AS [Claim Section Code], T7F3CD AS [Claim Trans Hdr Code], T7T8ID AS [GGN Claim User ID], 
                      T7WDJM AS [Job Number], T7JOBN AS Job, T7DJD1 AS [Entry Date], T7ETIM AS [Entered Time], T7T7F1 AS [GGN Claim Auth Entr Fg1], 
                      T7T7F2 AS [GGN Claim Auth Entr Fg2], T7T7F3 AS [GGN Claim Auth Entr Fg3], T7T7F4 AS [GGN Claim Auth Entr Fg4]
FROM         AWAC_Staging.dbo.ZKT7DF00_ClaimAuthEntries





