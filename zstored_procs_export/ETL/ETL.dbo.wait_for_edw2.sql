-- Database: ETL
-- Schema: dbo
-- Procedure: wait_for_edw2


CREATE PROC dbo.wait_for_edw2
AS 

BEGIN
	
        DECLARE @vsWait VARCHAR(10) = null

/****************************
Get wait status
****************************/

	WAITLOOP:

        SELECT @vsWait = etlData
        FROM EDW_Staging.dbo._ETLControl
        WHERE etlKey = 'edw2_wait'

		if isnull(@vsWait,'No') = 'Yes'
		BEGIN
	        WAITFOR DELAY '00:05:00'
			GOTO WAITLOOP
		END

END

