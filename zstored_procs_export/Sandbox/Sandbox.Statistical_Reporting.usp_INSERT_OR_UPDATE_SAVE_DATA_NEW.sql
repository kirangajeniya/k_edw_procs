-- Database: Sandbox
-- Schema: Statistical_Reporting
-- Procedure: usp_INSERT_OR_UPDATE_SAVE_DATA_NEW


CREATE   PROCEDURE [Statistical_Reporting].[usp_INSERT_OR_UPDATE_SAVE_DATA_NEW]
(
    @ID INT,
    @COLUMNID INT,
    @PREVIOUS_VALUE VARCHAR(MAX),
    @NEW_VALUE VARCHAR(MAX),
    @LOWTOLERANCEIND INT,
    @UPDATEIND INT,
    @CREATEDBY VARCHAR(100)
)
AS
BEGIN
    -- Update existing records if they match the criteria
    UPDATE s
    SET s.PROCESSEDINDICATOR = 2,
        s.ERROR_MESSAGE_DESCRIPTION = 'Data Unmarked for Processing since its re-saved.'
    FROM Statistical_Reporting.SAVE_DATA_FROM_UI s
    WHERE s.ID = @ID
      AND s.COLUMNID = @COLUMNID
      AND s.PROCESSEDINDICATOR = 0;

    -- Insert the record if it does not already exist
    IF NOT EXISTS (
        SELECT 1
        FROM Statistical_Reporting.SAVE_DATA_FROM_UI s
        WHERE s.ID = @ID
          AND s.COLUMNID = @COLUMNID
          AND s.PROCESSEDINDICATOR = 0
    )
    BEGIN
        INSERT INTO Statistical_Reporting.SAVE_DATA_FROM_UI
        (
            ID,
            COLUMNID,
            PREVIOUS_VALUE,
            NEW_VALUE,
            LOWTOLERANCEIND,
            UPDATEIND,
            CREATEDBY
        )
        VALUES
        (
            @ID,
            @COLUMNID,
            @PREVIOUS_VALUE,
            @NEW_VALUE,
            @LOWTOLERANCEIND,
            @UPDATEIND,
            @CREATEDBY
        );
    END
END;
