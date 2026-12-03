



CREATE  VIEW dbo.ZKG3_Claims_Trans_Amount
AS
SELECT     G3FANO AS [Claim Master Code], G3FBCD AS [Claim Section Code], G3F3CD AS [Claim Trans Hdr Code], G3F8CD AS [Claim Trans Amt Code], 
                      G3F8TO AS [Tran Amt (Orig Ccy)], G3F8MO AS [Mvmt Amt (Orig Ccy)], G3F8TA AS [Tran Amt (A/C Ccy)], G3F8MA AS [Mvmt Amt (A/C Ccy)], 
                      G3F8TB AS [Tran Amt (Base Ccy)], G3F8MB AS [Mvmt Amt (Base Ccy)], G3G3PO AS [CltrAmt Payment or O/S?], G3G3M1 AS [ClTrAmt Mvmt Type 1 Code],
                       G3G3M2 AS [ClTrAmt Mvmt Type 2 Code], G3AMCD AS [INCAS Amount Code], G3OLDT AS [GGN Outstanding Loss Date], 
                      G3GGOT AS [GGN Outstanding Type], G3G3AD AS [O/S Adjustment Type], G3G3P1 AS [GGN ClTrAmt Proc Flag 1], G3G3P2 AS [FGU Amount ?], 
                      G3R6QQ AS [Input Amount  (13,0)], G3E3F1 AS [Amount Retained Flag], G3G3F1 AS [Claim Trans Amount Flg 1], G3G3F2 AS [Claim Trans Amount Flg 2], 
                      G3G3F3 AS [Claim Trans Amount Flg 3], G3G3F4 AS [Claim Trans Amount Flg 4], G3G3F5 AS [Claim Trans Amount Flg 5], 
                      G3G3F6 AS [Claim Trans Amount Flg 6], G3G3F7 AS [Claim Trans Amount Flg 7], G3G3F8 AS [Claim Trans Amount Flg 8], 
                      G3G3F9 AS [Claim Trans Amount Flg 9], G3G3F0 AS [Claim Trans Amount Flg 10]
FROM         AWAC_Staging.dbo.ZKG3DF00_ClaimTransAmount_WHS





