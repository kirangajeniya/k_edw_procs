
CREATE VIEW kalido.att_rev_cd_grouping
AS

    SELECT  RevenueCodeGroupingCode COLLATE DATABASE_DEFAULT AS be_cd ,
            RevenueCodeGroupingName COLLATE DATABASE_DEFAULT AS be_name
    FROM    edw_staging.genius.RevenueCodeGrouping; 
    

