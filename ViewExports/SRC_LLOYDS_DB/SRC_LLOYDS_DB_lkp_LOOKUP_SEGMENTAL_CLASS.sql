

CREATE VIEW [lkp].[LOOKUP_SEGMENTAL_CLASS]
AS

SELECT
	[RiskCode] = CONVERT([varchar](10), [Lloyds Risk Code_Code]) COLLATE SQL_Latin1_General_CP1_CI_AS,
	[SegmentalClassFlagKey] = CONVERT([int], [Lloyds Segmental Class Flag_Code]),
	[SegmentalClassFlagDesc] = CONVERT([varchar](250), [Lloyds Segmental Class Flag_Name]) COLLATE SQL_Latin1_General_CP1_CI_AS,
	[SegmentalClass] = CONVERT([varchar](250), [Lloyds Segmental Class_Name]) COLLATE SQL_Latin1_General_CP1_CI_AS
FROM [MDS].[mdm].[Lloyds_Risk_Code_Segmental_Class_Mapping]
WHERE [ValidationStatus] = 'Validation Succeeded'
