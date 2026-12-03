



CREATE VIEW dbo.ZAI1_INCAS_Transaction_Code_ID
AS
SELECT     I1TRRF AS [Transaction Type Code], I1DA01 AS [Trans code/trans type fg1], I1DA02 AS [Trans code/trans type fg2], 
                      I1DA03 AS [Trans code/trans type fg3], I1DA04 AS [Trans code/trans type fg4], IATRCD AS [INCAS Transaction Code]
FROM         AWAC_Staging.dbo.ZAI1DF00_TransCdeTransTypeLink





