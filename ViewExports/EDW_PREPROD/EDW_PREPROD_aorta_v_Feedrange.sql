
CREATE VIEW [aorta].[v_Feedrange]
as
 SELECT * FROM OPENQUERY([feeds-db], 'Select * from Feeds.dbo.Feedrange')

