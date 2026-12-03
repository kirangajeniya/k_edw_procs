-- Database: Dashboard
-- Schema: dbo
-- Procedure: usp_Dashboard_Security_Copy


CREATE PROCEDURE dbo.usp_Dashboard_Security_Copy (@fromUserName VARCHAR(250) = NULL, @toUserName VARCHAR(250) = NULL, @AllowExpenseDetail VARCHAR(1) = 'N', @outputMsg VARCHAR(1000) OUTPUT)
AS 

  
/**********************************************************************************************************
 **   Name:    usp_Dashboard_Security_Copy
 **   Desc:    Copy Performance Dashboard security settings from an existing user to new user
 **
 **   Date:         Author:         Description:
 **   ----------    ------------   -------------------------------------
 **   03/15/2018    Brent Dej      Initial Version
 **   05/10/2023    Brent Dej      Add expense detail parameter (Y=Copy Expense Detail Settings, N=None)
 **   05/18/2023    Brent Dej      Eliminate NTName parameter, lookup in AD instead
 **   07/18/2023    Brent Dej      Handle NULL values in the AD Deleted flag
 **
 **********************************************************************************************************/  

   -- Get rid of performance killing displays
   SET nocount ON


   DECLARE @allRegions VARCHAR(50),  @toUserNTName VARCHAR(150)
   SELECT  @allRegions = 'Asia,Bermuda,Europe,Not Coded,US'


   IF @fromUserName IS NULL
      BEGIN
         SELECT @outputMsg = 'usp_Dashboard_Security_Copy -- Missing FROM user name passed as a parameter'
         RETURN 1
      END

   IF @toUserName IS NULL
      BEGIN
         SELECT @outputMsg = 'usp_Dashboard_Security_Copy -- Missing NEW user name passed as a parameter'
         RETURN 1
      END

   -- derive NT Name 
   IF (SELECT COUNT(*)
      FROM EDW_PREPROD.dbo.LOOKUP_AD_USERS lkp
      WHERE GivenName = LEFT(@ToUserName, CHARINDEX(' ',@ToUserName) - 1)
        AND SurName =  RIGHT(@ToUserName, LEN(@ToUserName) - CHARINDEX(' ',@ToUserName))
        AND ISNULL(Deleted,0) = 0 AND AccountDisabled = 0 AND NetworkID NOT LIKE 'admin-%') > 1
      BEGIN
         SELECT @outputMsg =  'usp_Dashboard_Security_Copy -- NEW user name is not unique within Active Directory: '+@ToUserName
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
         SELECT @outputMsg =  'usp_Dashboard_Security_Copy -- Cannot Find Windows Active Directory User Account for (check spelling): '+@toUserName
         RETURN 1
      END

   -- get User ID for first passed User Name
   DECLARE @fromUserID INT
   SELECT @fromUserID = UserID
      FROM admin.UserSecurity
      WHERE UserName = @fromUserName AND Active = 1

   IF @fromUserID IS NULL
      BEGIN
         SELECT @outputMsg =  'usp_Dashboard_Security_Copy -- The FROM user is not an active Dashboard user: '+@fromUserName
         RETURN 1
      END

   -- get User ID for second passed User Name
   DECLARE @toUserID INT
   SELECT @toUserID = UserID
      FROM admin.UserSecurity
      WHERE NTName = @toUserNTName  AND Active = 1

   IF @toUserID IS NOT NULL
      BEGIN
         SELECT @outputMsg =  'usp_Dashboard_Security_Copy -- The NEW user already exists as a Dashboard User: '+@toUserName+' '+@toUserNTName
         RETURN 1
      END

BEGIN TRANSACTION

BEGIN TRY

   -- PRINT 'usp_Dashboard_Security_Copy -- Copying Dashboard User: '+@fromUserName+' Permissions To: '+@toUserName

   -- if user exists, but is not enabled, archive old entry
   IF EXISTS (SELECT 1 FROM admin.UserSecurity WHERE NTName = @toUserNTName  AND Active = 0)
   BEGIN
      UPDATE TOP(1) admin.UserSecurity 
        SET NTName = NTNAME+CONVERT(VARCHAR(10),UserID), UserName = UserName+' '+CONVERT(VARCHAR(10),UserID)
        WHERE NTName = @toUserNTName AND Active = 0
   END


   -- add the new user
   INSERT admin.UserSecurity (ACCESS, NTName, UserName)
   VALUES ('USER',@toUserNTName,@toUserName)  
 
   SELECT @toUserID = UserID
      FROM admin.UserSecurity
      WHERE NTName = @toUserNTName

     INSERT admin.UserSegment (UserID, UserSegment)
     --
     SELECT @toUserID, UserSegment
     FROM admin.UserSegment
        WHERE UserID = @fromUserID AND Active = 1

     INSERT admin.UserRegion (UserID, UserRegion)
     --
     SELECT @toUserID, UserRegion
     FROM admin.UserRegion
        WHERE UserID = @fromUserID AND Active = 1

     INSERT admin.UserOffice (UserID, UserOffice)
     --
     SELECT @toUserID, UserOffice
     FROM admin.UserOffice
        WHERE UserID = @fromUserID AND Active = 1

     INSERT admin.UserBusinessType (UserID, UserBusinessType)
     --
     SELECT @toUserID, UserBusinessType
     FROM admin.UserBusinessType
        WHERE UserID = @fromUserID AND Active = 1

     INSERT admin.UserLineOfBusiness (UserID, UserLineOfBusiness)
     --
     SELECT @toUserID, UserLineOfBusiness
     FROM admin.UserLineOfBusiness
        WHERE UserID = @fromUserID AND Active = 1

     INSERT admin.RestrictSegment (UserID, RestrictSegment)
     --
     SELECT @toUserID, RestrictSegment
     FROM admin.RestrictSegment
        WHERE UserID = @fromUserID AND Active = 1

     INSERT admin.RestrictRegion (UserID, ExcludeRegion)
     --
     SELECT @toUserID, ExcludeRegion
     FROM admin.RestrictRegion
        WHERE UserID = @fromUserID AND Active = 1

     INSERT admin.RestrictOffice (UserID, RestrictOffice)
     --
     SELECT @toUserID, RestrictOffice
     FROM admin.RestrictOffice
        WHERE UserID = @fromUserID AND Active = 1

     INSERT admin.RestrictBusinessType (UserID, RestrictBusinessType)
     --
     SELECT @toUserID, RestrictBusinessType
     FROM admin.RestrictBusinessType
        WHERE UserID = @fromUserID AND Active = 1

     INSERT admin.RestrictLineOfBusiness (UserID, RestrictLineOfBusiness)
     --
     SELECT @toUserID, RestrictLineOfBusiness
     FROM admin.RestrictLineOfBusiness
        WHERE UserID = @fromUserID AND Active = 1

    -- Remove (exclude) expense detail access if necessary
    IF UPPER(@AllowExpenseDetail) != 'Y'
    BEGIN
    
       IF NOT EXISTS (SELECT 1 FROM  admin.RestrictRegion WHERE UserID = @toUserID)
          INSERT admin.RestrictRegion (UserID, ExcludeRegion) SELECT @toUserID, @allRegions
       ELSE
          UPDATE TOP(1) admin.RestrictRegion SET ExcludeRegion = @allRegions WHERE UserID = @toUserID
    END



   -- Done
   SELECT @outputMsg =  'usp_Dashboard_Security_Copy -- Dashboard User Successfully Added: '+@toUserName

   IF @@TRANCOUNT > 0  
       COMMIT TRANSACTION 

   RETURN 0
 END TRY


 BEGIN CATCH
    SELECT @outputMsg =  'usp_Dashboard_Security_Copy -- Adding Dashboard User Failed: '+@toUserName
    IF @@TRANCOUNT > 0  
        ROLLBACK TRANSACTION
    RETURN 1
 END CATCH


