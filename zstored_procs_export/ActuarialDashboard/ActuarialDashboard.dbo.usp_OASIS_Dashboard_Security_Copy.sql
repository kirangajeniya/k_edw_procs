-- Database: ActuarialDashboard
-- Schema: dbo
-- Procedure: usp_OASIS_Dashboard_Security_Copy


CREATE PROCEDURE dbo.usp_OASIS_Dashboard_Security_Copy (@fromUserName VARCHAR(250) = NULL, @toUserName VARCHAR(250) = NULL, @AllowExpenseDetail VARCHAR(1) = 'N', @outputMsg VARCHAR(1000) OUTPUT)
AS 

  
/**********************************************************************************************************
 **   Name:    usp_OASIS_Dashboard_Security_Copy
 **   Desc:    Copy Performance Dashboard security settings from an existing user to new user
 **
 **   Date:         Author:         Description:
 **   ----------    ------------   -------------------------------------
 **   03/15/2018    Brent Dej      Initial Version
 **   05/10/2023    Brent Dej      Add expense detail parameter (Y=Copy Expense Detail Settings, N=None)
 **   05/18/2023    Brent Dej      Eliminate NTName parameter, lookup in AD instead
 **   07/18/2023    Brent Dej      Handle NULL values in the AD Deleted flag
 **   17/10/2024	Vl.Savchuk     Adopted to Dashboard's version
 **
 **********************************************************************************************************/  

   -- Get rid of performance killing displays
   SET nocount ON


   DECLARE @allRegions VARCHAR(50),  @toUserNTName VARCHAR(150)
   SELECT  @allRegions = 'Asia,Bermuda,Europe,Not Coded,US'


   IF @fromUserName IS NULL
      BEGIN
         SELECT @outputMsg = 'usp_OASIS_Dashboard_Security_Copy -- Missing FROM user name passed as a parameter'
         RETURN 1
      END

   IF @toUserName IS NULL
      BEGIN
         SELECT @outputMsg = 'usp_OASIS_Dashboard_Security_Copy -- Missing NEW user name passed as a parameter'
         RETURN 1
      END

   -- derive NT Name 
   IF (SELECT COUNT(*)
      FROM EDW_PREPROD.dbo.LOOKUP_AD_USERS lkp
      WHERE GivenName = LEFT(@ToUserName, CHARINDEX(' ',@ToUserName) - 1)
        AND SurName =  RIGHT(@ToUserName, LEN(@ToUserName) - CHARINDEX(' ',@ToUserName))
        AND ISNULL(Deleted,0) = 0 AND AccountDisabled = 0 AND NetworkID NOT LIKE 'admin-%') > 1
      BEGIN
         SELECT @outputMsg =  'usp_OASIS_Dashboard_Security_Copy -- NEW user name is not unique within Active Directory: '+@ToUserName
         RETURN 1
      END
    
   SELECT @toUserNTName = 'AWACGBL\'+NetworkID
      FROM EDW_PREPROD.dbo.LOOKUP_AD_USERS lkp
      WHERE GivenName = LEFT(@ToUserName, CHARINDEX(' ',@ToUserName) - 1)
        AND SurName =  RIGHT(@ToUserName, LEN(@ToUserName) - CHARINDEX(' ',@ToUserName))
        AND ISNULL(Deleted,0) = 0 AND AccountDisabled = 0 AND NetworkID NOT LIKE 'admin-%'

   -- 2nd pass, if not found derive for multi-part given names
   IF @toUserNTName IS NULL
      BEGIN
        SELECT @toUserNTName = 'AWACGBL\'+NetworkID
           FROM EDW_PREPROD.dbo.LOOKUP_AD_USERS lkp
           WHERE GivenName = LEFT(@toUserName, LEN(@toUserName) - CHARINDEX(' ',REVERSE(@toUserName)) + 1) 
              AND SurName =  REVERSE(LEFT(REVERSE(@toUserName), CHARINDEX(' ',REVERSE(@toUserName)) - 1))
              AND ISNULL(Deleted,0) = 0 AND AccountDisabled = 0 AND NetworkID NOT LIKE 'admin-%'
      END

   IF @toUserNTName IS NULL
      BEGIN
         SELECT @outputMsg =  'usp_OASIS_Dashboard_Security_Copy -- Cannot Find Windows Active Directory User Account for: '+@toUserName
         RETURN 1
      END

   -- get User ID for first passed User Name
   DECLARE @fromUserID INT
   SELECT @fromUserID = UserID
      FROM dbo.OASIS_Security_UserID
      WHERE UserName = @fromUserName

   IF @fromUserID IS NULL
      BEGIN
         SELECT @outputMsg =  'usp_OASIS_Dashboard_Security_Copy -- The FROM user is not a Dashboard user: '+@fromUserName
         RETURN 1
      END

   -- get User ID for second passed User Name
   DECLARE @toUserID INT
   SELECT @toUserID = UserID
      FROM dbo.OASIS_Security_UserID
      WHERE UserName = @toUserName 

   IF @toUserID IS NOT NULL
      BEGIN
         SELECT @outputMsg =  'usp_OASIS_Dashboard_Security_Copy -- The NEW user already exists as a Dashboard User: '+@toUserName+' '+@toUserNTName
         RETURN 1
      END

BEGIN TRANSACTION

BEGIN TRY

   -- PRINT 'usp_OASIS_Dashboard_Security_Copy -- Copying Dashboard User: '+@fromUserName+' Permissions To: '+@toUserName

   -- add the new user, generting UserID key
   INSERT dbo.OASIS_Security_UserID (UserID, ACCESS, NTName, UserName)
   SELECT TOP(1) MAX([UserID]) + 1, 'USER',@toUserNTName,@toUserName
   FROM [dbo].[OASIS_Security_UserID]

 
   -- get generated UserID key
   SELECT @toUserID = UserID
      FROM dbo.OASIS_Security_UserID
      WHERE UserName = @toUserName


     INSERT [dbo].[OASIS_Security_ReduceBranchAND] ([UserID],[ReduceBranchAND])
     --
     SELECT @toUserID, [ReduceBranchAND]
     FROM [dbo].[OASIS_Security_ReduceBranchAND]
        WHERE UserID = @fromUserID


     INSERT [dbo].[OASIS_Security_ReduceBranchGroupAND] ([UserID],[ReduceBranchGroupAND])
     --
     SELECT @toUserID, [ReduceBranchGroupAND]
     FROM [dbo].[OASIS_Security_ReduceBranchGroupAND]
        WHERE UserID = @fromUserID


     INSERT [dbo].[OASIS_Security_ReduceBranchGroupOR] ([UserID],[ReduceBranchGroupOR])
     --
     SELECT @toUserID, [ReduceBranchGroupOR]
     FROM [dbo].[OASIS_Security_ReduceBranchGroupOR]
        WHERE UserID = @fromUserID


     INSERT [dbo].[OASIS_Security_ReduceBranchOR] ([UserID],[ReduceBranchOR])
     --
     SELECT @toUserID, [ReduceBranchOR]
     FROM [dbo].[OASIS_Security_ReduceBranchOR]
        WHERE UserID = @fromUserID


     INSERT [dbo].[OASIS_Security_ReduceLRC] ([UserID],[ReduceLRC])
     --
     SELECT @toUserID, [ReduceLRC]
     FROM [dbo].[OASIS_Security_ReduceLRC]
        WHERE UserID = @fromUserID


     INSERT [dbo].[OASIS_Security_ReduceReservingSegment] ([UserID],[ReduceReservingSegment])
     --
     SELECT @toUserID, [ReduceReservingSegment]
     FROM [dbo].[OASIS_Security_ReduceReservingSegment]
        WHERE UserID = @fromUserID

   -- Done
   SELECT @outputMsg =  'usp_OASIS_Dashboard_Security_Copy -- Dashboard User Successfully Added: '+@toUserName

   IF @@TRANCOUNT > 0  
       COMMIT TRANSACTION 

   RETURN 0
 END TRY


 BEGIN CATCH
    SELECT @outputMsg =  'usp_OASIS_Dashboard_Security_Copy -- Adding Dashboard User Failed: '+@toUserName
    IF @@TRANCOUNT > 0  
        ROLLBACK TRANSACTION
    RETURN 1
 END CATCH


