-- Database: ETL
-- Schema: Procede
-- Procedure: usp_Sanity_Check_RunSeq



CREATE Procedure [Procede].[usp_Sanity_Check_RunSeq]
	(
		@RunSeq int,
		@EnvironmentID Int
	)
AS
/*
*************************************************************************************************
* Database Name: ETL
* Object:Procede.usp_Sanity_Check_RunSeq
* Description: Checks if all paramters of this Run Sequence Number are OK
* Input Parameters:	@NewRunNumber
* Output Parameters: PassCheck as YES (Good) OR NO (Not Good)

*Execution:
	Exec Procede.usp_Sanity_Check_RunSeq 3

* Version History:
* -----------------------------------------------------------------------------------------------------------
* Date		Name				Version			Comments
* -----------------------------------------------------------------------------------------------------------
* 01/25/10	Vikram Bade			1.00			Initial Script Development
* 02/02/10	Vikram Bade			1.01			Development of Stored Procedure From Initial Script
* 02/16/10	Vikram Bade			1.02			Changed the Procedure Name From usp_SQL_Sanity_Check_RunSeq to usp_Sanity_Check_RunSeq
* 01/04/11	Vikram Bade			1.03			Added Environment ID to the Stored Procedure Parameters
* 02/21/12	Vikram Bade			2.00			Formatted the Stored Procedure as per Procedure Coding Standards
* -----------------------------------------------------------------------------------------------------------
*************************************************************************************************
*/
	SET NOCOUNT ON
    SET ANSI_WARNINGS OFF 
	
    DECLARE @vs_process_name VARCHAR(100) ,
        @vn_last_processed_event_id BIGINT ,
        @vn_max_event_id BIGINT ,
        @vdt_process_start_datetime DATETIME ,
        @vdt_process_end_datetime DATETIME ,
        @vn_rows_processed BIGINT ,
        @vdt_data_datetime DATETIME ,
        @vs_user_message VARCHAR(8000) ,
        @vn_error INT ,
        @vn_error_severity INT ,
        @vn_error_state INT ,
        @vs_object_name VARCHAR(50)
	--Declare Variables
	Declare @SeqCount Int
	Declare @PrevRunEndDate DateTime
	Declare @CheckCount Int
	Declare @PassCheck Bit

    SET @vn_error = 0
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID)
    SET @vn_rows_processed = 0
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP

BEGIN TRY
	BEGIN TRANSACTION
	
		--First, get End Date of Previous Run
		Select @PrevRunEndDate = RunEndDate
			From Procede.InwardBridge_Control 
			Where RunNumber = @RunSeq - 1 And BridgeType_ID In (1,2,3,4)

		--Drop the Sanity Check Temp Table if it already exists
		If object_id('TEMPDB..#SanityCheck') Is Not Null
				DROP TABLE #SanityCheck

		--Get the Counts of various Sanity Checks for us to validate
		Select 
			Sum(Case
				When (RunNumber > (@RunSeq - 1)) And (RunNumber != (@RunSeq - 1)) Then 1 -- Run Seq No is Greater than Prev Run Seq
				Else 0
			End) PrevRunSeqCheck
			,SUM(Case
				When (RunBeginDate = @PrevRunEndDate) Then 1 -- Begin Date is = Prev End Date
				Else 0
			End) RunDateCheck	
			,SUM(Case
				When (RunBeginDate < RunEndDate) Then 1 -- Start Date > End Date for a Run Seq
				Else 0
			End) RunBeginEndCheck
			,SUM(Case
				When RunBeginDate >= @PrevRunEndDate And RunEndDate > @PrevRunEndDate Then 1
				Else 0
			End) DateOverLapCheck --Check if Dates Do NOT overlap
			,COUNT(ControlID) BridgeCount	-- Total number of Bridges in this Run Seq
			Into #SanityCheck	
			From Procede.InwardBridge_Control
			Where RunNumber = @RunSeq And BridgeType_ID In (1,2,3,4)
			And EnvironmentID = @EnvironmentID
		
		
		--Do the Check Now to confirm all checks are OK
		Select @CheckCount = COUNT(*) From #SanityCheck
			Where BridgeCount != PrevRunSeqCheck
				And BridgeCount != RunDateCheck
				And BridgeCount != RunBeginEndCheck
				And BridgeCount != DateOverLapCheck

		--If the @CheckCount = 0, All Checks are OK
		If @CheckCount = 0
			Begin
				--All Checks are OK
				Select 'True' as PassCheck
			End
		Else
			--Not All Checks are OK, fail the Package
			Begin
				--All Checks are NOT OK
				Select 'False' as PassCheck
			End

	COMMIT TRANSACTION 
END TRY
BEGIN CATCH
        
        IF @@TRANCOUNT > 0 
            BEGIN
                ROLLBACK TRANSACTION ;
            END

        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP

        SET @vs_user_message = 'Error: Loading destination_table_name between '
            + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
            + CAST(@vn_max_event_id AS VARCHAR) + '.'

		/*Update etl_controller:*/

         EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = @vs_user_message,
            @pn_max_processed_event_id = @vn_max_event_id
            
		/*Log error in error_log table */

        EXEC etl.dbo.insert_error_log @process_name = @vs_process_name,
            @object_name = @vs_object_name, @user_message = @vs_user_message,
            @status = 0, @remedy = 'Contact EDW team'

		/*Raise error to SQL Agent*/

        SET @vs_user_message = ERROR_MESSAGE() ;
        SET @vn_error_severity = ERROR_SEVERITY() ;
        SET @vn_error_state = ERROR_STATE() ;

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

END CATCH



