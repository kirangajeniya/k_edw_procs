



CREATE VIEW dbo.ZACB_Transction_Type
AS
SELECT     CBTRRF AS [Transaction Type Code], CBD5GC AS [Tran Type Short Desc], CBD5GC AS [Tran Type Long Desc], 
                      CBD5GE AS [Accounting Period Required], CBD5GF AS [Net to Source required], CBD5GG AS [Premium Definition Type], 
                      CBD5GO AS [Auto Premium Amount Code], CBIJF1 AS [Sign Validation Type], CBD5GI AS [New/Existing Business], 
                      CBD5GJ AS [Transaction Type Flag 2], CBD5GK AS [Transaction Type Flag 3], CBD5GL AS [Transaction Type Flag 4], 
                      CBD5GM AS [Transaction Type Flag 5], CBD5GN AS [Transaction Type Flag 6]
FROM         AWAC_Staging.dbo.ZACBDF00_TransactionType ZACBDF00





