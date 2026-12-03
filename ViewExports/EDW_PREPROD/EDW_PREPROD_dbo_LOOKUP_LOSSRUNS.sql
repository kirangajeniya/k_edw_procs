
CREATE VIEW dbo.LOOKUP_LOSSRUNS
AS

SELECT	[Schedule] = CONVERT(VARCHAR(50), [Schedule_Name]) COLLATE SQL_Latin1_General_CP1_CI_AS,
		[PolicyNumber] = CONVERT(VARCHAR(500), [Policy Number]) COLLATE Latin1_General_CI_AI,
		[RecipientList] = CONVERT(VARCHAR(500), [Recipient List]) COLLATE SQL_Latin1_General_CP1_CI_AS,
		[ccList] = CONVERT(VARCHAR(500), [CC List]) COLLATE SQL_Latin1_General_CP1_CI_AS,
		[LRType] = CONVERT(VARCHAR(50), [Type_Name]) COLLATE SQL_Latin1_General_CP1_CI_AS,
		[LastUpdated] = CONVERT(DATETIME, [LastChgDateTime]),
		[LRNotes] = CONVERT(VARCHAR(500), ISNULL([Notes], '')) COLLATE SQL_Latin1_General_CP1_CI_AS
FROM	[MDS].[mdm].[Loss_Run]

