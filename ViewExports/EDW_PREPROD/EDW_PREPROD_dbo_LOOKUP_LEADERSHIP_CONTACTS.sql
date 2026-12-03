
CREATE VIEW dbo.LOOKUP_LEADERSHIP_CONTACTS
AS
SELECT	[Leader_Name] = CONVERT(VARCHAR(200), [Leader Name]) COLLATE SQL_Latin1_General_CP1_CI_AS,
		[Type] = CONVERT(VARCHAR(200), [Type]) COLLATE SQL_Latin1_General_CP1_CI_AS
FROM	[MDS].[mdm].[Leadership_Contacts]

