-- Database: DM_DataStandard
-- Schema: dbo
-- Procedure: usp_Get_ActiveDirectory_GroupByGUID


CREATE PROCEDURE dbo.usp_Get_ActiveDirectory_GroupByGUID (@GUID uniqueidentifier = NULL)
AS
BEGIN
	-- SET NOCOUNT ON added to prevent extra result sets from
	-- interfering with SELECT statements.
	SET NOCOUNT ON;
	SELECT
		ad.KalidoID,
			ad.GUID,
			ad.Email,
			ad.DistName,
			ad.Description,
			ad.Manager,
			ad.Deleted,
			src.System
	FROM
		dbo.ActiveDirectoryGroup ad
			LEFT JOIN dbo.Source src
				ON ad.SourceID = src.SourceID
	WHERE UPPER(ad.GUID) = UPPER(@GUID)
	
END
