



CREATE VIEW dbo.ZSE2_Statistics_Section
AS
SELECT     E2E0CD AS [GGN Stats Header Seq], E2E2CD AS [GGN Stats Section Seq], E2MANU AS [Master Number], E2MASE AS [Master Sequence], 
                      E2MAEO AS [Master Endorsement Number], E2RKRS AS [Section Sequence], E2SDSQ AS [Section Detail Sequence], 
                      E2SFEN AS [Section Detail Endmt No.], E2FANO AS [Claim Master Code], E2FBCD AS [Claim Section Code], E2PRCO AS [Product Code], 
                      E2KPSQ AS [Product Sequence], E2RECD AS [Section Type Code], E2SXCD AS [Sub-Section Type Code], E2RGCD AS [Risk Grade Code], 
                      E2C1CD AS [Class 1 Code], E2C2CD AS [Class 2 Code], E2C3CD AS [Class 3 Code], E2C4CD AS [Class 4 Code], E2G1CD AS [General1 Code], 
                      E2G2CD AS [General2 Code], E2T1CD AS [Trade 1 Code], E2T2CD AS [Trade 2 Code], E2A1CD AS [First Area Code], E2A2CD AS [Second Area Code], 
                      E2A3CD AS [Third Area Code], E2SFL1 AS [S D Fg 1 Values List Code], E2SFV1 AS [S D Flag 1], E2SFL2 AS [S D Fg 2 Values List Code], 
                      E2SFV2 AS [S D Flag 2], E2SFL3 AS [S D Fg 3 Values List Code], E2SFV3 AS [S D Flag 3], E2SFL4 AS [S D Fg 4 Values List Code], 
                      E2SFV4 AS [S D Flag 4], E2SFL5 AS [S D Fg 5 Values List Code], E2SFV5 AS [S D Flag 5], E2SFL6 AS [S D Fg 6 Values List Code], 
                      E2SFV6 AS [S D Flag 6], E2CVSQ AS [Coverage Sequence], E2CVEN AS [Coverage Endorsement No.], E2CTCC AS [Coverage Category], 
                      E2CTCO AS [Coverage Type Code], E2RTCD AS [Rating Basis Code], E2CVN3 AS [Coverage Number 1 - 9 Dgt], E2CVT1 AS [Coverage Number Type 1], 
                      E2CVN4 AS [Coverage Number 2 - 9 Dgt], E2CVT2 AS [Coverage Number Type 2], E2E2F1 AS [GGN Stats Sec Proc Flag 1], 
                      E2E2F2 AS [GGN Stats Sec Proc Flag 2], E2E2F3 AS [GGN Stats Sec Proc Flag 3], E2E2F4 AS [GGN Stats Sec Proc Flag 4], 
                      E2E2F5 AS [GGN Stats Sec Proc Flag 5], E2E2F6 AS [GGN Stats Sec Proc Flag 6], E2E2F7 AS [GGN Stats Sec Proc Flag 7], 
                      E2E2F8 AS [GGN Stats Sec Proc Flag 8]
FROM         AWAC_Staging.dbo.ZSE2DF00_StatisticsSection





