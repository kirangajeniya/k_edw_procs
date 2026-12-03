



CREATE VIEW dbo.ZUNI_Name_Involvements
AS
SELECT     NINACD AS [Name Code], NIISSQ AS [Name Involvement Sequence], NIU1CD AS [Usage Type 1 Code], NIU2CD AS [Usage Type 2 Code], 
                      NICOCD AS [INCAS Company Code], NILECD AS [INCAS Ledger Code], NIACID AS [INCAS 3 Chr Account Code], NISBCD AS [INCAS Sub Account Code], 
                      NIADCD AS [Address Code], NINUCD AS [Name Usage Type Code], NIMANU AS [Master Number], NIMASE AS [Master Sequence], 
                      NIRKRS AS [Section Sequence], NINRGU AS [Narrative Group Code], NIFANO AS [Claim Master Code], NIFBCD AS [Claim Section Code], 
                      NIFDCD AS [Claim Litigation Code], NIFECD AS [Claim Recovery Code], NIFCCC AS [Claim Block Cat Code], NINISD AS [Name Inv Start Date], 
                      NINIED AS [Name Inv End Date], NINIMS AS [Name Inv Maintenance Sts], NINITP AS [Name Involvement Type]
FROM         AWAC_Staging.dbo.ZUNIDF00_NameInvolvement ZUNIDF00





