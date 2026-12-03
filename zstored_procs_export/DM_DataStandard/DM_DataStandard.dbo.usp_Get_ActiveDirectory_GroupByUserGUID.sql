-- Database: DM_DataStandard
-- Schema: dbo
-- Procedure: usp_Get_ActiveDirectory_GroupByUserGUID


CREATE PROCEDURE [dbo].[usp_Get_ActiveDirectory_GroupByUserGUID] (@GUID uniqueidentifier = NULL)
AS
BEGIN
	-- SET NOCOUNT ON added to prevent extra result sets from
	-- interfering with SELECT statements.
	SET NOCOUNT ON;
	SELECT
		grp.KalidoID,
		grp.GUID,
		grp.Email,
		grp.DistName,
		grp.Description,
		grp.Manager,
		grp.Deleted,
		src.System
	FROM
		dbo.ActiveDirectoryCrossRef xref
			INNER JOIN dbo.ActiveDirectoryUser usr
				ON usr.UserID = xref.UserID
			INNER JOIN dbo.ActiveDirectoryGroup grp
				ON grp.GroupID = xref.GroupID
			LEFT JOIN dbo.Source src
				ON usr.SourceID = src.SourceID
	WHERE UPPER(usr.GUID) = UPPER(@GUID)
	
END

