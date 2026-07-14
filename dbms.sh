#!/bin/bash

DB_DIR="./databases"

mkdir -p $DB_DIR 

mainMenu(){
    echo "------------------"
    echo "  Main Menu DBMS"
    echo "------------------"

    PS3="Enter your choice: "
    select choice in "Create Database" "List Databases" "Drop Database" "Connect To Database" "Run SQL Code" "Exit"
    do 
        case $choice in
            "Create Database")
                createDB
                ;;
            "List Databases")
                listDB
                ;;
            "Drop Database")
                dropDB
                ;;
            "Connect To Database")
                connectDB
                ;;
            "Run SQL Code")
                sqlShell
                ;;
            "Exit")
                echo Exit Done
                exit 0
                ;;
            *)
                echo Invalid Choice
                ;;
        esac
    done
}



createDB() {
    read -p "Enter Database Name: " dbName
    
    if [[ ! "$dbName" =~ ^[a-zA-Z0-9]+$ ]]; then
        echo "Error: Invalid name. Use letters and numbers only."
        return
    fi

    if [ -d "$DB_DIR/$dbName" ]; then
        echo "Error: Database '$dbName' already exists."
    else
        mkdir "$DB_DIR/$dbName"
        echo "Database '$dbName' created successfully."
    fi
}

listDB() {
    echo "--- Existing Databases ---"
    
    if [ -z "$(ls -A $DB_DIR)" ]; then
        echo "No databases found."
    else
        ls -F "$DB_DIR" | grep "/" | tr -d "/"
    fi
    echo "--------------------------"
}



dropDB() {
    read -p "Enter Database Name to Drop: " dbName
    
    if [ -d "$DB_DIR/$dbName" ]; then
        rm -r "$DB_DIR/$dbName"
        echo "Database '$dbName' dropped successfully."
    else
        echo "Error: Database not found."
    fi
}


connectDB() {
    read -p "Enter Database Name to Connect: " dbName
    
    if [ -d "$DB_DIR/$dbName" ]; then
        echo "Connecting to '$dbName'..."
        tableMenu "$dbName"
    else
        echo "Error: Database not found."
    fi
}


tableMenu() {
    currDB=$1 
    echo "=============================="
    echo "   Database: $currDB"
    echo "=============================="
    
    PS3="DB ($currDB) > "
    select choice in "Create Table" "List Tables" "Drop Table" "Insert into Table" "Select From Table" "Delete From Table" "Update Table" "Back to Main Menu"
    do
        case $choice in
            "Create Table") 
                createTable 
                ;;
            "List Tables") 
                listTables 
                ;;
            "Drop Table") 
                dropTable 
                ;;
            "Insert into Table") 
                insertTable 
                ;;
            "Select From Table") 
                selectTable 
                ;;
            "Delete From Table") 
                deletTable
                ;;
            "Update Table") 
                updateTable 
                ;;
            "Back to Main Menu") 
                break  
                ;;
            *) echo "Invalid option." ;;
        esac
    done
}

createTable() {
    read -p "Enter Table Name: " tableName

    if [ -f "$DB_DIR/$currDB/$tableName" ]; then
        echo "Error: Table already exists."
        return
    fi

    read -p "Enter Number of Columns: " colsNum

    metaData=""
    primaryKeySet=0

    for (( i=1; i<=$colsNum; i++ ))
    do
        echo "--- Column $i ---"
        read -p "Name: " colName
        
        echo "Type: "
        select colType in "int" "string"
        do
            case $colType in
                int|string) break ;;
                *) echo "Invalid choice." ;;
            esac
        done

        isPK="no"
        if [ $primaryKeySet -eq 0 ]; then
            read -p "Is this the Primary Key (PK)? (y/n): " pkChoice
            if [[ "$pkChoice" == "y" || "$pkChoice" == "Y" ]]; then
                isPK="yes"
                primaryKeySet=1
            fi
        fi

        # Append to metadata string (separator is usually | or :)
        # Format: colName:Type:isPK
        if [ $i -eq $colsNum ]; then
            metaData+="$colName:$colType:$isPK"
        else
            metaData+="$colName:$colType:$isPK|"
        fi
    done

    # Save files
    touch "$DB_DIR/$currDB/$tableName"
    echo "$metaData" > "$DB_DIR/$currDB/$tableName.meta"
    
    echo "Table '$tableName' created successfully!"
}

listTables() {
    echo "--- Tables in $currDB ---"
    ls "$DB_DIR/$currDB" | grep -v ".meta"
    if [ $? -ne 0 ]; then
        echo "No tables found."
    fi
    echo "-------------------------"
}

dropTable() {
    read -p "Enter Table Name to Drop: " tableName
    
    if [ -f "$DB_DIR/$currDB/$tableName" ]; then
        rm "$DB_DIR/$currDB/$tableName"
        rm "$DB_DIR/$currDB/$tableName.meta"
        echo "Table '$tableName' dropped successfully."
    else
        echo "Error: Table not found."
    fi
}

insertTable() {
    read -p "Enter Table Name: " tableName

    if [ ! -f "$DB_DIR/$currDB/$tableName" ]; then
        echo "Error: Table does not exist."
        return
    fi

    # Read metadata file
    # Format was: colName:Type:isPK|colName:Type:isPK
    cols=$(cat "$DB_DIR/$currDB/$tableName.meta")
    
    # Split metadata into an array using '|' as delimiter
    IFS='|' read -r -a colArray <<< "$cols"

    row=""
    colIndex=1

    for col in "${colArray[@]}"; do
        # Split individual column details by ':'
        IFS=':' read -r colName colType isPK <<< "$col"

        echo "Enter value for $colName ($colType):"
        read val

        # 1. Validate Data Type
        if [[ "$colType" == "int" ]]; then
            # Check if input is an integer
            if [[ ! "$val" =~ ^[0-9]+$ ]]; then
                echo "Error: Value must be an Integer!"
                return
            fi
        fi

        # 2. Validate Primary Key (Uniqueness)
        if [[ "$isPK" == "yes" ]]; then
            # Check if value exists in the specific column (field) of the data file
            # We use cut to extract the specific column and grep to search
            if [ -s "$DB_DIR/$currDB/$tableName" ]; then
                 exists=$(cut -d':' -f$colIndex "$DB_DIR/$currDB/$tableName" | grep -w "$val")
                 if [[ -n "$exists" ]]; then
                     echo "Error: Primary Key '$val' already exists."
                     return
                 fi
            fi
        fi

        # Append value to row string
        if [[ -z "$row" ]]; then
            row="$val"
        else
            row="$row:$val"
        fi

        ((colIndex++))
    done

    # Save the complete row to the table file
    echo "$row" >> "$DB_DIR/$currDB/$tableName"
    echo "Row inserted successfully."
}


selectTable() {
    read -p "Enter Table Name: " tableName
    
    if [ ! -f "$DB_DIR/$currDB/$tableName" ]; then
        echo "Error: Table does not exist."
        return
    fi

    echo "1. Select All Columns"
    echo "2. Select Specific Row (Search by Column)"
    read -p "Enter Choice: " option

    # Get Column Names for the Header
    # We strip the types and PK flags to just show Names (e.g., id:int:yes -> id)
    header=$(awk -F: 'BEGIN {ORS=":"} {print $1}' "$DB_DIR/$currDB/$tableName.meta")
    # Remove trailing colon
    header=${header%:}

    echo "------------------------------------------------"
    if [ "$option" == "1" ]; then
        # Print Header + Data | formatted as a table
        (echo "$header"; cat "$DB_DIR/$currDB/$tableName") | column -t -s ':' 
    
    elif [ "$option" == "2" ]; then
        read -p "Enter Column Number to Search: " colNum
        read -p "Enter Value: " searchVal
        
        # Print Header
        echo "$header" | column -t -s ':'
        # Search using awk in the specific column
        awk -F: -v c="$colNum" -v v="$searchVal" '$c == v' "$DB_DIR/$currDB/$tableName" | column -t -s ':'
    else
        echo "Invalid Option"
    fi
    echo "------------------------------------------------"
}


deleteFromTable() {
    read -p "Enter Table Name: " tableName
    if [ ! -f "$DB_DIR/$currDB/$tableName" ]; then
        echo "Error: Table does not exist."
        return
    fi

    read -p "Enter Value of Primary Key to Delete: " pkValue

    # Find which column is the PK
    # We read the meta file line by line (using separator |)
    colIndex=1
    pkColIndex=0
    IFS='|' read -r -a colArray <<< "$(cat "$DB_DIR/$currDB/$tableName.meta")"
    
    for col in "${colArray[@]}"; do
        IFS=':' read -r colName colType isPK <<< "$col"
        if [[ "$isPK" == "yes" ]]; then
            pkColIndex=$colIndex
            break
        fi
        ((colIndex++))
    done

    if [ $pkColIndex -eq 0 ]; then
        echo "Error: No Primary Key defined for this table."
        return
    fi

    # Create a temporary file excluding the row
    # awk reads the file, if column[pkIndex] != pkValue, it prints the line
    awk -F: -v col="$pkColIndex" -v val="$pkValue" '$col != val' "$DB_DIR/$currDB/$tableName" > "$DB_DIR/$currDB/$tableName.tmp"
    
    # Overwrite the original file
    mv "$DB_DIR/$currDB/$tableName.tmp" "$DB_DIR/$currDB/$tableName"
    
    echo "Record deleted successfully."
}


updateTable() {
    read -p "Enter Table Name: " tableName
    if [ ! -f "$DB_DIR/$currDB/$tableName" ]; then
        echo "Error: Table does not exist."
        return
    fi

    read -p "Enter Primary Key of Row to Update: " pkValue

    # 1. Find the Row
    # We need the PK column index to find the correct row
    colIndex=1
    pkColIndex=0
    # Map column names to indices
    # We'll store meta info in arrays for easy access later
    declare -a colNames
    declare -a colTypes
    declare -a colPKs

    IFS='|' read -r -a colArray <<< "$(cat "$DB_DIR/$currDB/$tableName.meta")"
    
    for col in "${colArray[@]}"; do
        IFS=':' read -r colName colType isPK <<< "$col"
        colNames+=("$colName")
        colTypes+=("$colType")
        colPKs+=("$isPK")
        
        if [[ "$isPK" == "yes" ]]; then
            pkColIndex=$colIndex
        fi
        ((colIndex++))
    done

    # Check if Row exists
    rowContent=$(awk -F: -v c="$pkColIndex" -v v="$pkValue" '$c == v' "$DB_DIR/$currDB/$tableName")

    if [ -z "$rowContent" ]; then
        echo "Error: Row not found."
        return
    fi

    echo "Current Row: $rowContent"
    
    # 2. Ask Which Column to Update
    echo "Columns: ${colNames[*]}"
    read -p "Enter Column Name to Update: " updateCol

    # Find the index of the column to update
    targetIndex=-1
    targetType=""
    targetIsPK=""
    
    for i in "${!colNames[@]}"; do
        if [[ "${colNames[$i]}" == "$updateCol" ]]; then
            targetIndex=$(($i + 1)) # awk uses 1-based indexing
            targetType="${colTypes[$i]}"
            targetIsPK="${colPKs[$i]}"
            break
        fi
    done

    if [ $targetIndex -eq -1 ]; then
        echo "Error: Column not found."
        return
    fi

    # 3. Get New Value & Validate
    read -p "Enter New Value ($targetType): " newVal

    # Type Validation
    if [[ "$targetType" == "int" ]]; then
        if [[ ! "$newVal" =~ ^[0-9]+$ ]]; then
            echo "Error: Value must be an Integer!"
            return
        fi
    fi

    # PK Uniqueness Check (if updating the PK itself)
    if [[ "$targetIsPK" == "yes" ]]; then
        if grep -q "$newVal" "$DB_DIR/$currDB/$tableName"; then
            echo "Error: Primary Key already exists."
            return
        fi
    fi

    # 4. Perform Update
    # We use awk to replace the field ONLY in the line where PK matches
    awk -F: -v pkCol="$pkColIndex" -v pkVal="$pkValue" -v targetCol="$targetIndex" -v newVal="$newVal" \
    'BEGIN {OFS=":"} { if ($pkCol == pkVal) $targetCol = newVal; print $0; }' \
    "$DB_DIR/$currDB/$tableName" > "$DB_DIR/$currDB/$tableName.tmp" && mv "$DB_DIR/$currDB/$tableName.tmp" "$DB_DIR/$currDB/$tableName"

    echo "Row updated successfully."
}


sqlShell() {
    echo "------------------------------------------"
    echo "      SQL Mode (Type 'exit' to quit)"
    echo "   Supported: CREATE DATABASE, DROP DATABASE"
    echo "------------------------------------------"
    
    while true; do
        read -p "SQL > " query
        
        # 1. Remove optional semicolon at the end
        query=${query%;}
        
        # 2. Parse the command using Regex
        # Check for EXIT
        if [[ "$query" == "exit" ]]; then
            break
        fi

        # Check for CREATE DATABASE
        if [[ "$query" =~ ^CREATE\ DATABASE\ (.*)$ ]]; then
            dbName=${BASH_REMATCH[1]} # Captures the name
            
            # Reuse our validation logic inline or call a modified function
            # For simplicity, we just run the logic here:
            if [ -d "$DB_DIR/$dbName" ]; then
                echo "Error: Database exists."
            else
                mkdir -p "$DB_DIR/$dbName"
                echo "Database '$dbName' created via SQL."
            fi

        # Check for DROP DATABASE
        elif [[ "$query" =~ ^DROP\ DATABASE\ (.*)$ ]]; then
            dbName=${BASH_REMATCH[1]}
            if [ -d "$DB_DIR/$dbName" ]; then
                rm -r "$DB_DIR/$dbName"
                echo "Database '$dbName' dropped via SQL."
            else
                echo "Error: Database not found."
            fi
        
        else
            echo "Error: SQL Syntax not supported in this version."
        fi
    done
}

tableMenu(){
    
    echo "------------------"

    PS3="Enter your choice: "
    select choice in "Create Table" "Insert Into Table" "List Tables" "Drop Table" "Select From Table" "Delete From Table" "Update Table" "Exit" 
    do 
        case $choice in
            "Create Table")
                read -p "Enter Table Name: " name
                touch $name.meta $name.data
                read -p "Enter Columns Name In This Format: column_name datatype constraints," > $name.meta
                echo Done
                ;;
            "Insert Into Table")
                read -p "Enter Table Name: " name
                read -p "Enter Num Of Rows: " rows
                echo "Enter Data"
                for ((i=0;i<rows;i++)); do
                    read >$name.data
                done
                echo Done
                ;;
            "List Tables")
                ls 
                ;;
            "Drop Table")
                read -p "Enter Table Name: " name
                sudo rm $name.data $name.meta
                echo Done
                ;;
            "Select From Table")
                read -p "Enter Table Name: " name
                PS3="Select By Columns Or Rows Or All: "
                select choice in "Columns" "Rows" "All"
                do
                    case $choice in
                        "Columns")
                            read -p "Enter Columns Name: " columns
                            row_nums= nl $name.meta | grep "columns"
                            cols=$(awk '{print [$row_nums]}' $name.data)
                            echo $cols
                            ;;
                        "Row")
                            read -p "Enter A Range: " range
                            sed -n ''$range'p' $name.data
                            ;;
                        "All")
                            cat $name.data
                            ;;
                    esac
                done
                ;;
            "Delete From Table")
                read -p "Enter Table Name: " name
                read -p "Enter An ID: " id
                sed -i "/^$id,/d" $name.data
                echo Done
                ;;
            "Update Table")
                read -p "Enter Table Name: " name
                read -p "Enter An ID: " id
                read -p "Enter Column Name: " col
                read -p "Enter New Value: " val
                row_num= nl $name.meta | grep "col"
                awk -v id="$id" -v val="$val" 'BEGIN{OFS=""} { 
                    if ($1 == id) $row_num = val;
                }'
                echo Done
                ;;
            "Exit")
                exit 0
                echo Exit Done
                ;;
            *)
                echo "Invalid"
                ;;
        esac
    done
}






mainMenu