-- Database: dbmonitor
-- Schema: dbo
-- Procedure: get_index_frag_level

CREATE proc get_index_frag_level (@idxname varchar(100), @tblname varchar(500) )
as

 SELECT
                      ps.database_id AS 'databaseID'
                    , QUOTENAME(DB_NAME(ps.database_id)) AS 'databaseName'
                    , ps.OBJECT_ID AS 'objectID', OBJECT_NAME(ps.OBJECT_ID)
                    , ps.index_id AS 'indexID'
                    , ps.partition_number AS 'partitionNumber'
                    , SUM(ps.avg_fragmentation_in_percent) AS 'fragmentation'
                    , SUM(ps.page_count) AS 'page_count'
                    , os.range_scan_count
                    , GETDATE() AS 'scanDate'
                FROM sys.dm_db_index_physical_stats(5, OBJECT_ID(@idxname), Null , Null, 'LIMITED') AS ps
                Join sys.dm_db_index_operational_stats(5, OBJECT_ID(@idxname), Null , Null) AS os
                    ON ps.database_id = os.database_id
                    And ps.OBJECT_ID = os.OBJECT_ID
                    and ps.index_id = os.index_id
                    And ps.partition_number = os.partition_number
                    
                WHERE 
                OBJECT_NAME(ps.OBJECT_ID) = @tblname
					 and avg_fragmentation_in_percent >= 0 
                    And ps.index_id > 0 -- ignore heaps
                    And ps.index_level = 0 -- leaf-level nodes only, supports @scanMode
                GROUP BY ps.database_id 
                    , QUOTENAME(DB_NAME(ps.database_id)) 
                    , ps.OBJECT_ID 
                    , ps.index_id 
                    , ps.partition_number 
                    , os.range_scan_count
               
               