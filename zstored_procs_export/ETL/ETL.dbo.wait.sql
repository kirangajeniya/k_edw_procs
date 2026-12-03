-- Database: ETL
-- Schema: dbo
-- Procedure: wait


CREATE PROC [dbo].[wait] 
AS 
/***************************************Begin Wait Function************************************************************/

BEGIN
	
        DECLARE @vdtPackageStartDate AS DATETIME ,
                @vdtWaitForGeniusKalido AS DATETIME ,
                @vnStartTime AS INT ,
                @vnWaitFlag AS BIT= 0 ,
                @vdtNow AS DATETIME ,
                @vsDelay VARCHAR(10)= ''


/****************************
Get package startdatetime
****************************/

        SET @vdtPackageStartDate = GETDATE()

/*****************************
Get package starttime in int
e.g. 2130 for 21:30 or 8:30PM
******************************/

        SELECT  @vnStartTime = CONVERT(INT, LEFT(REPLACE(CONVERT(VARCHAR(8), @vdtPackageStartDate, 8), ':', ''), 4))

/*******************************************************************************************
We do not want the wait condition to apply if the package was run at 2:00am in the morning
In that case the package will wait till 12:00AM the next day
********************************************************************************************/

        IF @vnStartTime BETWEEN 1600 AND 2359 ----if the starttime is between 04:00PM and 23:59PM...Arbitrary range
            BEGIN
                SET @vnWaitFlag = 1
            END

/************************************************
@vdtWaitForGeniusKalido is 12:00AM, this will start the darwin extracts
*************************************************/

        SELECT  @vdtWaitForGeniusKalido = DATEADD("d", 1, CONVERT(DATETIME, CONVERT(VARCHAR(10), @vdtPackageStartDate, 101))) ,
                @vdtNow = GETDATE()


        IF ( ( @vdtNow < @vdtWaitForGeniusKalido ) AND ( @vnWaitFlag = 1 ) ) 
            BEGIN
                SET @vsDelay = etl.dbo.fn_Get_Duration(@vdtNow, @vdtWaitForGeniusKalido)---convert datediff in 00:00:00 format
                WAITFOR DELAY @vsDelay
            END

		IF EXISTS (SELECT 1 FROM etl.support.server_domain WHERE DOMAIN IN ('UAT'))
		BEGIN
	
/*******************************************************************************************
We do not want the wait condition to apply if the package was run at 2:00am in the morning
In that case the package will wait till 20:30PM the next day
********************************************************************************************/

            IF @vnStartTime BETWEEN 1600 AND 2030 ----if the starttime is between 04:00PM and 20:30PM...Arbitrary range
                BEGIN
                    SET @vnWaitFlag = 1
                END

/************************************************
@vdtWaitForGeniusKalido is 20:30PM, this will start the genius kalido procs then 
darwin extract is now part of edw2 and will start at midnight on kal-prod server task
*************************************************/

            SELECT  @vdtWaitForGeniusKalido = DATEADD("d", 1, CONVERT(DATETIME, CONVERT(VARCHAR(10), @vdtPackageStartDate, 101))) - CAST('03:30' AS datetime) ,
                    @vdtNow = GETDATE()


            IF ( ( @vdtNow < @vdtWaitForGeniusKalido )
                 AND ( @vnWaitFlag = 1 )
               ) 
                BEGIN
                    SET @vsDelay = etl.dbo.fn_Get_Duration(@vdtNow, @vdtWaitForGeniusKalido)---convert datediff in 00:00:00 format
                    WAITFOR DELAY @vsDelay
                END

		END

/***************************************End Of Wait Function************************************************************/

END

