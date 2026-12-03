-- Database: ActuarialDashboard
-- Schema: dbo
-- Procedure: usp_GM_OASIS_Dashboard_Security_Delete


CREATE PROCEDURE dbo.usp_GM_OASIS_Dashboard_Security_Delete (@delUserName VARCHAR(250) = NULL, @outputMsg VARCHAR(1000) OUTPUT)
AS 
   -- Get rid of performance killing displays
   SET nocount ON

   IF @delUserName IS NULL
      BEGIN
         SELECT @outputMsg = 'usp_GM_OASIS_Dashboard_Security_Delete -- Missing user name passed as a parameter'
         RETURN 1
      END

   -- get User ID for passed User Name
   DECLARE @deleteUserID INT
   SELECT @deleteUserID = UserID
      FROM dbo.GM_OASIS_Security_UserID
      WHERE UserName = @delUserName 

   IF @deleteUserID IS NULL
      BEGIN
         SELECT @outputMsg = 'usp_GM_OASIS_Dashboard_Security_Delete -- The user does not exist: ' + @delUserName
         RETURN 1
      END

BEGIN TRANSACTION

BEGIN TRY

   --PRINT 'usp_GM_OASIS_Dashboard_Security_Delete -- Deleting Dashboard User: '+@delUserName

     DELETE FROM [dbo].[GM_OASIS_Security_ReduceBranchAND]
        WHERE UserID = @deleteUserID

     DELETE FROM [dbo].[GM_OASIS_Security_ReduceBranchGroupAND]
        WHERE UserID = @deleteUserID

     DELETE FROM [dbo].[GM_OASIS_Security_ReduceBranchGroupOR]
        WHERE UserID = @deleteUserID

     DELETE FROM [dbo].[GM_OASIS_Security_ReduceBranchOR]
        WHERE UserID = @deleteUserID

     DELETE FROM [dbo].[GM_OASIS_Security_ReduceLRC]
        WHERE UserID = @deleteUserID

     DELETE FROM [dbo].[GM_OASIS_Security_ReduceReservingSegment]
        WHERE UserID = @deleteUserID

     DELETE TOP(1) FROM [dbo].[GM_OASIS_Security_UserID]
        WHERE UserID = @deleteUserID

     SELECT @outputMsg = 'usp_GM_OASIS_Dashboard_Security_Delete -- GM OASIS Dashboard User Successfully Removed: ' + @delUserName

   -- Done
   IF @@TRANCOUNT > 0  
       COMMIT TRANSACTION 
   RETURN 0

END TRY

 BEGIN CATCH
    SELECT @outputMsg = 'usp_GM_OASIS_Dashboard_Security_Delete -- Removing GM OASIS Dashboard User Failed: ' + @delUserName
    IF @@TRANCOUNT > 0  
        ROLLBACK TRANSACTION
    RETURN 1
 END CATCH
