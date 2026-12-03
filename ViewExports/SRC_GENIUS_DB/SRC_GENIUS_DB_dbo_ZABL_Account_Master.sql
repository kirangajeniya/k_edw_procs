



CREATE VIEW dbo.ZABL_Account_Master
AS
SELECT     BLMPNB AS [Account Master Sequence], BLCNCD AS [Company Name Code], BLMABN AS [Branch Name Code], BLB541 AS [Cost-Centre Code], 
                      BLMHCD AS [Account Code], BLMECD AS [Sub-Account Code], BLOYCD AS [Account Speed Code], BLSSST AS [Sensitive Account?], 
                      BLSTST AS [Accounting Account Status], BLSUST AS [Brought Forward Frequency], BLSVST AS [Settlement Account ?], BLS1TX AS [Long Description], 
                      BLS2TX AS [Short Description], BLS3TX AS [ISO Code], BLOZCD AS [Major A_C Type Code], BLO0CD AS [Minor A_C Type Code], 
                      BLMSCD AS [Account Analysis 1 Code], BLMTCD AS [Account Analysis 2 Code], BLMWCD AS [Account Analysis 3 Code], 
                      BLMXCD AS [Account Analysis 4 Code], BLGBSF AS [Security Field], BLMTNB AS [Head Account Account Mast], BLNRGU AS [Narrative Group Code], 
                      BLO3CD AS [A_C Team Name Code], BLO4CD AS [Handled By Name Code], BLO2CD AS [Sort Order Code], BLO5CD AS [Statement C/O Name Code], 
                      BLADCD AS [Address Code], BLHSCN AS [Contact Name Code], BLMUNB AS [Contact Address Code], BLS4ST AS [Print Statement ?], 
                      BLS5ST AS [Print Ledger List ?], BLS6ST AS [Account Master Flag 1], BLS7ST AS [Account Master Flag 2], BLS8ST AS [Account Master Flag 3], 
                      BLS9ST AS [Account Master Flag 4], BLTAST AS [Account Master Flag 5], BLTBST AS [Account Master Flag 6], BLTCST AS [Account Master Flag 7], 
                      BLTDST AS [Account Master Flag 8], BLTEST AS [Account Master Flag 9], BLTFST AS [Account Master Flag 10], BLTGST AS [Account Master Flag 11], 
                      BLTHST AS [Account Master Flag 12], BLTIST AS [Account Master Flag 13], BLTJST AS [Account Master Flag 14], BLTKST AS [Account Master Flag 15], 
                      BLS9TX AS [Account Master Text 1], BLTATX AS [Account Master Text 2], BLAWVA AS [Account Master Amount 1], BLAXVA AS [Account Master Amount 2],
                       BLO7CD AS [Spare 1 Name Code], BLO8CD AS [Spare 2 Name Code]
FROM         AWAC_Staging.dbo.ZABLDF00_AccountMaster





