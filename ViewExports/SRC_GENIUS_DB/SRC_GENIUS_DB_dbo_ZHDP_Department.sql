




CREATE VIEW dbo.ZHDP_Department
AS
SELECT     
	ZHDPDF00.DPDPCD AS [Department Code], 
	ZHDPDF00.DPUSQ5 AS [Filter Five], 
	ZHDPDF00.DPRCID AS [Record Identifier], 
	ZHDPDF00.DPDPDS AS [Department Description], 
	ZHDPDF00.DPDPSD AS [Department Short Desc], 
	ZHDPDF00.DPDPC1 AS [Department Col Heading 1], 
	ZHDPDF00.DPDPC2 AS [Department Col Heading 2], 
	ZHDPDF00.DPDPF1 AS [Department Flag 1], 
	ZHDPDF00.DPDPF2 AS [Department Flag 2], 
	ZHDPDF00.DPDPF3 AS [Department Flag 3], 
	ZHDPDF00.DPDPF4 AS [Department Flag 4], 
	ZHDPDF00.DPDP01 AS [Department Prnter], 
	ZHDPDF00.DPDP02 AS [Department Code 01], 
	ZHDPDF00.DPDP03 AS [Department Code 02], 
	ZHDPDF00.DPDP04 AS [Department Code 03]

FROM         AWAC_Staging.dbo.ZHDPDF00_Department as ZHDPDF00







