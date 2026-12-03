
CREATE VIEW [lp7].[MSTR_AWH_Concide]
AS

SELECT	DISTINCT OrigSgngNmbr [OrigSigningNumber],
		CONVERT(DATETIME, [OrigSgngDate], 103)	[OrigSigningDate]
FROM	[lp7].[MSTR_AWH]

