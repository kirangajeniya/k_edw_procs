-- Database: DM_DataStandard
-- Schema: dbo
-- Procedure: usp_Get_ActiveDirectory_Group


CREATE PROCEDURE dbo.usp_Get_ActiveDirectory_Group (@GroupName VARCHAR(250) = NULL)
AS
BEGIN
	-- SET NOCOUNT ON added to prevent extra result sets from
	-- interfering with SELECT statements.
	SET NOCOUNT ON;
	
	IF (@GroupName IS NULL)
	BEGIN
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
	END
	ELSE BEGIN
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
		WHERE UPPER(ad.KalidoID) = UPPER(@GroupName)
	END
END
