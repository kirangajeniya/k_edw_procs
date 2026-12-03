-- Database: EDW_PREPROD
-- Schema: Reporting
-- Procedure: usp_Dim_Notes

CREATE PROCEDURE Reporting.usp_Dim_Notes (
    @refreshType                 AS VARCHAR(20) = 'Incremental', -- {'Incremental', 'Full refresh'}
    @incrementalRelativePeriods AS int = 0,
    @fullRefreshMinYear         AS int = 1900
)
AS

    -- ===================================================
    -- Description: 
    --                 Dim_Notes
    -- ===================================================

    SET NOCOUNT ON;
    DECLARE 
        @cutOffDate AS DATE = '2999-01-01',
        @prevLoadDate AS DATE;

---------------------------------------------------------------
    -- STEP 1) Check and set run variables
    ---------------------------------------------------------------
    IF (UPPER(@refreshType) = 'INCREMENTAL' AND @incrementalRelativePeriods BETWEEN -60 AND 0)
        BEGIN 
            SET @refreshType = 'Incremental';
            IF @incrementalRelativePeriods = 0 SET @incrementalRelativePeriods = -1;     -- default current plus previous closed (GWP, Claims may trim down to 0 but not worth it here)
            SET @cutOffDate = (
                SELECT CAST(REPLACE(MIN(cutOffPeriod), '/', '-') + '-01' AS DATE)
                FROM (SELECT CloseDate, LAG(ReportingMonth, ABS(@incrementalRelativePeriods)) OVER (ORDER BY ReportingMonth) AS cutOffPeriod FROM EDW_PREPROD.dbo.LOOKUP_MONTH_END) x
                WHERE GETDATE() <= DATEADD(DAY, 2, CloseDate) -- (+2 day buffer to clear monthend)
            );
            PRINT 'Incremental load, @cutOffDate: ' + FORMAT(@cutOffDate, 'dd/MM/yyyy');
        END
            
    ELSE IF UPPER(@refreshType) = 'FULL REFRESH'
        BEGIN
            SET @refreshType = 'Full refresh';
            SET @cutOffDate = DATEFROMPARTS( @fullRefreshMinYear, 1, 1 );
            PRINT 'Full refresh. Truncate, @cutOffDate: ' + FORMAT(@cutOffDate, 'dd/MM/yyyy');
        END
    
    ELSE
        BEGIN
            PRINT 'BAD PARAMETERS - @refreshType: ' + @refreshType + ' {Incremental/Full refresh}; @incrementalRelativePeriods: ' + cast(@incrementalRelativePeriods AS varchar(20));
            RETURN
        END;
    ---------------------------------------------------------------
    
    -------------------------------------------
    -- STEP 2) Extract lists of UPDATES/INSERTS
    -------------------------------------------

    -- i) *UPDATES* (DELETE, INSERT) Existing NoteType_Attribute entries with any ca_hash changes
    --     *ONLY* applicable to incremental refresh
    DROP TABLE IF EXISTS #UWO_Dim_Notes_UPDATES;
    CREATE TABLE #UWO_Dim_Notes_UPDATES (Note_Type_ID VARCHAR(30));
    
    IF @refreshType = 'Incremental'
    BEGIN
        INSERT INTO #UWO_Dim_Notes_UPDATES
        Select
		dn.Note_Type_ID 
		From [AW_SRC].[genius_cui].[NOTES_TYPE] nt
		Inner Join Reporting.Dim_Notes dn 
		on nt.Note_Type_ID = dn.Note_Type_ID_Source
		and nt.NOTE_TYPE_DESC = 'Genius_CUI_Notes'
		
        WHERE EXISTS 
		( -- ca_hash changes (existing)
           SELECT 1
           FROM Reporting.Dim_Notes    ca
           WHERE ca.Note_TYPE_ID_Source = nt.NOTE_TYPE_ID
            AND ca.ca_hash <> HASHBYTES('SHA2_256', CONCAT(
                nt.NOTE_TYPE_ID,
				nt.NOTE_TYPE_DESC,
				'Genius_CUI_Notes'
            ))
        )
        
        -- OPTION (RECOMPILE);
        
        PRINT '  Dim Notes updates: ' + FORMAT(@@ROWCOUNT, '#,0') + ' Note_Type_IDs';
    END


    -----------

    -- ii) *INSERTS*     new Claims Note_Type_ID entries not present in Notes_Attributes *NEW entries, no delete*
    DROP TABLE IF EXISTS #UWO_Dim_Notes_INSERTS;
    CREATE TABLE #UWO_Dim_Notes_INSERTS (Note_Type_ID VARCHAR(30));
    
    INSERT INTO #UWO_Dim_Notes_INSERTS 
    SELECT
	NOTE_TYPE_ID
	From [AW_SRC].[genius_cui].[NOTES_TYPE] Note_Type
	Where NOTE_TYPE_ID not in (Select Note_TYPE_ID_Source From Reporting.Dim_Notes )
    OPTION (RECOMPILE) 
    PRINT '  NoteType new entries: ' + FORMAT(@@ROWCOUNT, '#,0') + ' Note_Type_IDs';

    -----------
        
        
    BEGIN TRY
        BEGIN TRANSACTION;    

        ---------------------------------------------------------------
        -- STEP 3) DELETE / TRUNCATE records to be replaced
        ---------------------------------------------------------------
        IF @refreshType = 'Incremental'   -- list of Note_Type_IDs to be DELETED
            BEGIN
                DELETE FROM Reporting.Dim_Notes
                WHERE Note_Type_ID IN ( SELECT Note_Type_ID FROM #UWO_Dim_Notes_UPDATES )
                PRINT 'Incremental Note_Type_IDs delete: ' + FORMAT(@@ROWCOUNT, '#,0') + ' rows deleted';
            END
                
        ELSE IF @refreshType = 'Full refresh'
            BEGIN
                TRUNCATE TABLE Reporting.Dim_Notes
                PRINT 'Full refresh. Truncate. Load all Notes from Note_Type_IDs'
				
				INSERT INTO #UWO_Dim_Notes_INSERTS 
				SELECT
				NOTE_TYPE_ID
				From [AW_SRC].[genius_cui].[NOTES_TYPE] Note_Type
				Where NOTE_TYPE_ID not in (Select Note_TYPE_ID_Source From Reporting.Dim_Notes )
				OPTION (RECOMPILE) 
				PRINT '  Note_Type new entries: ' + FORMAT(@@ROWCOUNT, '#,0') + ' Note_Type_IDs';

            END;
        ---------------------------------------------------------------

        ---------------------------------------------------------------
        -- STEP 4) Main Build
        ---------------------------------------------------------------
        INSERT INTO Reporting.Dim_Notes 
		(
			Note_Type_Source,
			Note_TYPE_ID_Source,
			Note_Type_Desc_Source,
			Note_Type_Desc,
			ca_hash
        )

           SELECT
                'Genius_CUI_Notes' as Note_Type_Source,
                NOTE_TYPE_ID,
				NOTE_TYPE_DESC,
				NOTE_TYPE_DESC,
                HASHBYTES('SHA2_256', CONCAT(
				NOTE_TYPE_ID,
				NOTE_TYPE_DESC,
				NOTE_TYPE_DESC
                ))
                  AS ca_hash

			From [AW_SRC].[genius_cui].[NOTES_TYPE] Note_Type
			Where NOTE_TYPE_ID in 
			( 
				Select NOTE_TYPE_ID From #UWO_Dim_Notes_UPDATES
				Union All
				Select Note_Type_Id From #UWO_Dim_Notes_INSERTS
			  )
			Order By NOTE_TYPE_ID
            ;
                
            -- =============================================
            -- End of custom code
            -- =============================================


        PRINT FORMAT(@@ROWCOUNT, '#,0') + ' rows inserted';
        COMMIT TRANSACTION; 
    END TRY

    BEGIN CATCH
        IF @@TRANCOUNT > 0
            BEGIN
                ROLLBACK TRANSACTION;
            END;
        THROW;
    END CATCH;


    -- Final tidy up CCI
    IF @refreshType = 'Full refresh'
        ALTER INDEX PK_DIM_Notes ON Reporting.Dim_Notes REBUILD;
    ELSE
        ALTER INDEX PK_DIM_Notes ON Reporting.Dim_Notes REORGANIZE; --WITH (COMPRESS_ALL_ROW_GROUPS = ON) -- ...REBUILD
    
