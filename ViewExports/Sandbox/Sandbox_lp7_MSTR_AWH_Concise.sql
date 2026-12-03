



CREATE VIEW [lp7].[MSTR_AWH_Concise]
AS

SELECT	DISTINCT OrigSgngNmbr [OrigSigningNumber],
		CONVERT(DATETIME, [OrigSgngDate], 103)	[OrigSigningDate],
		[LeadFollow]		,[TransStatus]
FROM	[lp7].[MSTR_AWH]
WHERE	CONVERT(DATETIME, [OrigSgngDate],103) < '2019-02-01'
--AND NOT [TransStatus] = 'N'


