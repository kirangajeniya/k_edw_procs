
CREATE VIEW premium_singapore.VW_Statistics
AS
    SELECT  A.styp AS StatTypeCode ,
            A.stypel AS [StatCodeLong Desc] ,
            A.stypes AS [StatCodeShort Desc] ,
            B.sval AS [StatValueCode] ,
            B.svald AS [StatValueShortDesc] ,
            B.slimit AS [ValueLimit] ,
            B.svalld AS [StatValueLongDesc] ,
            B.colno
    FROM    premium_singapore.xmm047 A
            JOIN premium_singapore.xmm048 B ON A.styp = B.styp;

