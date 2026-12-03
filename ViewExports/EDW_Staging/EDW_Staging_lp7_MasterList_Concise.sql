
CREATE VIEW [lp7].[MasterList_Concise]
AS

SELECT DISTINCT 
		OrigSgngNmbr [OrigSigningNumber],
		CONVERT(DATETIME, [OrigSgngDate], 103)	[OrigSigningDate],
		[UMR],
		[LeadFollow],
		[TransStatus]
FROM	[MDS].[mdm].[Lloyds_Part_7_Master_List]
--FROM	[lp7].[MasterList]



