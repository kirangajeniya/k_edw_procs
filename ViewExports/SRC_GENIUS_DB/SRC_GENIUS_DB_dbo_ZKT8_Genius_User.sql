



CREATE VIEW dbo.ZKT8_Genius_User
AS
SELECT     T8T8ID AS [GENIUS User ID], T8T8UN AS [User Name], T8T9UG AS [GGN Claim User Grade], T8MABN AS [Branch Name Code], 
                      T8DPCD AS [Department Code], T8T6GC AS [GGN Claim Ath lvl Grp Cde], T8KMPT AS Printer, T8NUCD AS [Name Usage Type Code], 
                      T8T8P1 AS [Office Address part 1], T8T8P2 AS [Office Address part 2], T8T8F1 AS [User Flag 1], T8T8F2 AS [User Flag 2], T8T8F3 AS [User Flag 3], 
                      T8T8F4 AS [User Flag 4], T8T8F5 AS [User Flag 5], T8T8F6 AS [User Flag 6], T8T8F7 AS [User Flag 7], T8T8F8 AS [User Flag 8], 
                      T8A101 AS [Superior GENIUS User ID], T8A102 AS [U/W Class Name]
FROM         AWAC_Staging.dbo.ZKT8DF00_User





