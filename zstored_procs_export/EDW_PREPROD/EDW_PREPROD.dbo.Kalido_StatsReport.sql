-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: Kalido_StatsReport

CREATE PROCEDURE dbo.Kalido_StatsReport
 --***************************************************************************
 --*  Type:   User-Defined Procedure 
 --*  Desc:   Writes a row to the table defined as an input parameter
 --*
 --*  Parameters      Description
 --*  ------------------------------------------------------------------------
 --*  @@Stats_table   Input string that contains the Table Name
 --*  @@Stats_msg     The message to be written
 --*  @@Stats_commit  Should there be a commit (default Y)
 --*  
 --*  Return          0 for success
 --***************************************************************************
	@@stats_table	NVARCHAR(60),
	@@stats_msg		NVARCHAR(255),
	@@stats_commit	NVARCHAR(1) = 'Y'
AS

-- StatsReport
-- Write error message to stats/error table (input param) if Kalido reference data loader has failed
--
-- Table Name 	    : Passed from calling procedure


    DECLARE @l_sql		NVARCHAR(500)
    DECLARE @l_item_number	BIGINT
    DECLARE @cmd 			NVARCHAR(4000)
    DECLARE @parameters 	NVARCHAR(4000)

    IF @@stats_commit = 'Y'
    BEGIN
       BEGIN TRAN
    END

    EXEC Kalido_nextVal 'STATS_SEQ',@l_item_number output
  
    SET @cmd = 'insert into '+@@stats_table+' (item_number,item_date,item_text) VALUES (@l_item_number,getdate(),@@stats_msg)'
	
    SET @parameters = '@l_item_number BIGINT, @@stats_msg nvarchar(255)'

    EXEC sp_executesql @cmd, @parameters, @l_item_number = @l_item_number, @@stats_msg = @@stats_msg

    IF @@stats_commit = 'Y'
    BEGIN
    	COMMIT TRAN
    END

    -- return 0 as if this fails then no point in reporting it as the main calling procedure has already failed 
    RETURN 0

