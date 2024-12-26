#!/bin/bash

if [ -d run ]; then
    rm -rf run
fi

mkdir -p run

if [ -d syn/run ]; then
    rm -rf syn/run
fi

mkdir -p syn/run

cd sbst &&\
make distclean
