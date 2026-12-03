
CREATE VIEW dbo.ICRUREP_Revenue_Code
AS
SELECT     IAAMCD AS [INCAS Amount Code], IAAMDS AS [Revenue Code Description], IAAMSD AS [Revenue Code Sh Descr], IAPRFG AS [Premium Flag], 
                      IACMFG AS [Claim Flag], IAEXFG AS [Expense Flag], IAXDFG AS [Exchange Diff Flag], IARVFG AS [Reserve Flag], IACMTY AS [Claim Type], 
                      IAXDTY AS [Exchange Diff Type], IARVCD AS [Reserve Code (INCAS)], IARZFG AS [Reserve Release Flag], IADOSQ AS [Summary Accumulation Seq], 
                      IADOSG AS [Report Default Sign], IAOLNM AS [Old Array Name], IARCFD AS [Record Delete Flag]
FROM         dbo.ICRUREP_INCASRevenueCode

